clear; clc; close all;
script_dir = fileparts(mfilename('fullpath'));
path_in  = fullfile(script_dir, 'Results');
path_out = fullfile(script_dir, 'Results');
if ~exist(path_out,'dir'); mkdir(path_out); end
load(fullfile(path_in, 'GC_Group_Results_200Hz.mat'), 'Group');
alpha = 0.001;
ci_level = 100*(1-alpha);
conds      = {'like','neutral','dislike'};
cond_names = {'Like','Neutral','Dislike'};
colors     = { [0.85 0.1 0.1], [0.5 0.5 0.5], [0.1 0.3 0.85] };
plot_range = [0 30];
do_smooth = true;
smooth_hz = 0.6;
min_sig_hz = 0.8;
strip_alpha = 0.40;
show_thr = false;
show_thr_line  = show_thr;
show_sig_strip = true;
freq = Group.(conds{1}).freq(:);
idx  = freq >= plot_range(1) & freq <= plot_range(2);
f    = freq(idx);
df   = mean(diff(freq));
smooth_win = max(1, round(smooth_hz/df));
if mod(smooth_win,2)==0, smooth_win = smooth_win + 1; end
min_sig_pts = max(1, round(min_sig_hz/df));
plot_one_dir(Group, conds, cond_names, colors, idx, f, plot_range, ...
    do_smooth, smooth_win, min_sig_pts, strip_alpha, ...
    show_thr_line, show_sig_strip, ci_level, ...
    'A2S', 'Amygdala \rightarrow SMG', ...
    fullfile(path_out, 'GrandAvg_GC_Amyg2SMG_clean.png'));
plot_one_dir(Group, conds, cond_names, colors, idx, f, plot_range, ...
    do_smooth, smooth_win, min_sig_pts, strip_alpha, ...
    show_thr_line, show_sig_strip, ci_level, ...
    'S2A', 'SMG \rightarrow Amygdala', ...
    fullfile(path_out, 'GrandAvg_GC_SMG2Amyg_clean.png'));
fprintf('✅ Step7 完成：输出到 %s\n', path_out);
function plot_one_dir(Group, conds, cond_names, colors, idx, f, plot_range, ...
    do_smooth, smooth_win, min_sig_pts, strip_alpha, ...
    show_thr_line, show_sig_strip, ci_level, ...
    dirFlag, title_str, save_path)
    fig = figure('Color','w'); hold on;
    Yall = [];
    Y  = cell(1,numel(conds));
    TH = cell(1,numel(conds));
    SIG = cell(1,numel(conds));
    for c = 1:numel(conds)
        cond = conds{c};
        if strcmpi(dirFlag,'A2S')
            y_raw  = Group.(cond).A2S_mean(:);
            th_raw = Group.(cond).thr.A2S(:);
        else
            y_raw  = Group.(cond).S2A_mean(:);
            th_raw = Group.(cond).thr.S2A(:);
        end
        y_raw  = y_raw(idx);
        th_raw = th_raw(idx);
        if do_smooth
            y  = movmean(y_raw,  smooth_win);
            th = movmean(th_raw, smooth_win);
        else
            y  = y_raw;
            th = th_raw;
        end
        y(y<0)=0; th(th<0)=0;
        sig = (y > th);
        sig = remove_short_runs(sig, min_sig_pts);
        Y{c}   = y;
        TH{c}  = th;
        SIG{c} = sig;
        Yall = [Yall; y; th];
    end
    ymax = max(Yall) * 1.08;
    if isempty(ymax) || ~isfinite(ymax) || ymax <= 0, ymax = 1; end
    xlim(plot_range); ylim([0 ymax]);
    grid off; box on;
    xlabel('Frequency (Hz)'); ylabel('GC');
    title(title_str);
    if show_sig_strip
        strip_h   = 0.03 * ymax;
        strip_gap = 0.01 * ymax;
        base_y0   = 0.00 * ymax;
        for c = 1:numel(conds)
            y1 = base_y0 + (c-1)*(strip_h + strip_gap);
            y2 = y1 + strip_h;
            draw_sig_strip(f, SIG{c}, colors{c}, strip_alpha, y1, y2);
        end
    end
    h_real = gobjects(1,numel(conds));
    for c = 1:numel(conds)
        col = colors{c};
        col_thr = 0.55*col + 0.45*[1 1 1];
        if show_thr_line
            plot(f, TH{c}, '--', 'Color', col_thr, 'LineWidth', 1.8, 'HandleVisibility','off');
        end
        h_real(c) = plot(f, Y{c}, '-', 'Color', col, 'LineWidth', 2.6, ...
            'DisplayName', cond_names{c});
    end
    extra = gobjects(0);
    if show_thr_line
        extra(end+1) = plot(nan, nan, '--', 'Color', [0.25 0.25 0.25], 'LineWidth', 1.8, ...
            'DisplayName', sprintf('%.1f%% permutation CI', ci_level));
    end
    if show_sig_strip
        extra(end+1) = patch(nan, nan, [1 1 1], ...
            'FaceAlpha', 1, ...
            'EdgeColor', [0 0 0], 'LineWidth', 1, ...
            'DisplayName', sprintf('Significant (Real > %.1f%% CI)', ci_level));
    end
    if isempty(extra)
        legend(h_real, 'Location','northeast');
    else
        legend([h_real(:); extra(:)], 'Location','northeast');
    end
    set(fig, 'Units', 'centimeters');
    set(fig, 'Position', [10, 10, 15, 8]);
    saveas(fig, save_path);
end
function sig2 = remove_short_runs(sig, min_len)
    sig = sig(:);
    sig2 = false(size(sig));
    if ~any(sig), return; end
    d = diff([false; sig; false]);
    starts = find(d==1);
    ends   = find(d==-1)-1;
    for k = 1:numel(starts)
        if (ends(k)-starts(k)+1) >= min_len
            sig2(starts(k):ends(k)) = true;
        end
    end
end
function draw_sig_strip(f, sig, color, alpha, y1, y2)
    f = f(:); sig = sig(:);
    if ~any(sig), return; end
    d = diff([false; sig; false]);
    starts = find(d==1);
    ends   = find(d==-1)-1;
    for k = 1:numel(starts)
        f1 = f(starts(k));
        f2 = f(ends(k));
        p = patch([f1 f2 f2 f1], [y1 y1 y2 y2], color, ...
            'FaceAlpha', alpha, 'EdgeColor', 'none', 'HandleVisibility','off');
        p.Annotation.LegendInformation.IconDisplayStyle = 'off';
    end
end
