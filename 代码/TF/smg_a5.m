clear; clc; close all;
path_diff  = 'E:\wdp\TF\tf_results_smg_clean\';
save_dir = path_diff;
alpha = 0.05;
plot_freq_lim = [1, 40];
plot_time_lim = [-0.5, 1.5];
plot_yticks   = [4, 12, 24, 36];
fixed_clim = [-0.1449, 0.1449];
comparisons = {
    'dislike', 'like',    'dislike vs like';
    'like',    'neutral', 'like vs neutral';
    'dislike', 'neutral', 'dislike vs neutral';
};
fprintf('==== Step6_Huang: Grand Average & Statistics (signrank) ====\n');
results = struct();
global_max_val = 0;
for ci = 1:size(comparisons, 1)
    cond_A    = comparisons{ci, 1};
    cond_B    = comparisons{ci, 2};
    label_en  = comparisons{ci, 3};
    fprintf('\n--- 数据处理 %d/%d: %s ---\n', ci, size(comparisons,1), label_en);
    fname_base     = sprintf('TF_%s_vs_%s', cond_A, cond_B);
    fig_title_base = sprintf('%s vs %s', cond_A, cond_B);
    patt      = sprintf('*_diff_%s_vs_%s.mat', cond_A, cond_B);
    file_list = dir(fullfile(path_diff, patt));
    need_invert = false;
    if isempty(file_list)
        patt_rev = sprintf('*_diff_%s_vs_%s.mat', cond_B, cond_A);
        file_list = dir(fullfile(path_diff, patt_rev));
        if ~isempty(file_list)
            fprintf('  [提示] 找到反向文件，将自动取反 (x -1)\n');
            need_invert = true;
        else
            fprintf('  [警告] 未找到文件跳过: %s\n', patt);
            continue;
        end
    end
    grand_data = [];
    subj_count = 0;
    for fi = 1:numel(file_list)
        fpath = fullfile(path_diff, file_list(fi).name);
        S = load(fpath);
        if ~isfield(S, 'tf_diff'), continue; end
        tf_diff = S.tf_diff;
        if need_invert
            tf_diff = -tf_diff;
        end
        tf_diff_mean = mean(tf_diff, 3, 'omitnan');
        if subj_count == 0
            [n_freq, n_time] = size(tf_diff_mean);
            grand_data = nan(n_freq, n_time, numel(file_list));
            if isfield(S, 'freqs')
                freqs = S.freqs;
            else
                freqs = linspace(plot_freq_lim(1), plot_freq_lim(2), n_freq);
            end
            times = linspace(-0.5, 1.5, n_time);
        end
        subj_count = subj_count + 1;
        grand_data(:, :, subj_count) = tf_diff_mean;
    end
    if subj_count == 0, continue; end
    grand_data = grand_data(:, :, 1:subj_count);
    GA_mean = mean(grand_data, 3, 'omitnan');
    h_mask = false(n_freq, n_time);
    p_vals = nan(n_freq, n_time);
    fprintf('  开始 signrank 检验...\n');
    for fi = 1:n_freq
        for ti = 1:n_time
            vals = squeeze(grand_data(fi, ti, :));
            vals = vals(~isnan(vals));
            if numel(vals) >= 3
                [p, h] = signrank(vals, 0, 'alpha', alpha);
                h_mask(fi, ti) = logical(h);
                p_vals(fi, ti) = p;
            end
        end
    end
    current_max = max(abs(GA_mean(:)));
    if current_max > global_max_val
        global_max_val = current_max;
    end
    out_mat = fullfile(save_dir, [fname_base '_GA_and_stats.mat']);
    cond_A_name = cond_A; cond_B_name = cond_B;
    save(out_mat, 'GA_mean', 'h_mask', 'p_vals', 'freqs', 'times', ...
                  'cond_A_name', 'cond_B_name', 'alpha');
    results(ci).fname_base     = fname_base;
    results(ci).fig_title_base = fig_title_base;
    results(ci).label_en       = label_en;
    results(ci).GA_mean        = GA_mean;
    results(ci).h_mask         = h_mask;
    results(ci).freqs          = freqs;
    results(ci).times          = times;
    results(ci).valid          = true;
end
if isempty(fixed_clim)
    if global_max_val == 0
        global_max_val = 1;
    end
    clim_range = [-global_max_val, global_max_val];
    fprintf('\n[设定] 自动提取的全局统一色阶范围: [%.4f, %.4f]\n', clim_range(1), clim_range(2));
else
    clim_range = fixed_clim;
    fprintf('\n[设定] 使用手动指定的统一色阶范围: [%.4f, %.4f]\n', clim_range(1), clim_range(2));
end
for ci = 1:numel(results)
    if isempty(results(ci).valid) || ~results(ci).valid
        continue;
    end
    fname_base     = results(ci).fname_base;
    fig_title_base = results(ci).fig_title_base;
    label_en       = results(ci).label_en;
    GA_mean        = results(ci).GA_mean;
    h_mask         = results(ci).h_mask;
    freqs          = results(ci).freqs;
    times          = results(ci).times;
    fig_offset = (ci - 1) * 40;
    f1 = figure('Name', [fig_title_base ' GA'], 'Color', 'w', ...
        'Position', [100 + fig_offset, 100 + fig_offset, 500, 400]);
    imagesc(times, freqs, GA_mean);
    axis xy; colormap('jet');
    clim(clim_range);
    title([label_en ' - Grand Average'], 'FontSize', 14);
    xlabel('Time (s)'); ylabel('Frequency (Hz)');
    xline(0, 'k--', 'LineWidth', 1.5);
    ylim(plot_freq_lim); xlim(plot_time_lim);
    set(gca, 'YTick', plot_yticks, 'FontSize', 12, 'LineWidth', 1);
    save_name1 = fullfile(save_dir, [fname_base '_1_GA_mean.png']);
    saveas(f1, save_name1);
    sig_img = double(~h_mask);
    f2 = figure('Name', [fig_title_base ' SigMask'], 'Color', 'w', ...
        'Position', [700 + fig_offset, 100 + fig_offset, 500, 400]);
    imagesc(times, freqs, sig_img);
    axis xy;
    colormap(gca, gray(2));
    clim([0, 1]);
    cb2 = colorbar;
    cb2.Ticks = [0.25, 0.75];
    cb2.TickLabels = {'p < 0.05', 'p > 0.05'};
    cb2.TickLength = 0;
    title([label_en ' - Significance Mask'], 'FontSize', 12);
    xlabel('Time (s)'); ylabel('Frequency (Hz)');
    xline(0, 'k--', 'LineWidth', 1.5);
    ylim(plot_freq_lim); xlim(plot_time_lim);
    set(gca, 'YTick', plot_yticks, 'FontSize', 12, 'LineWidth', 1);
    save_name2 = fullfile(save_dir, [fname_base '_2_SigMask_blackSig.png']);
    saveas(f2, save_name2);
    f3 = figure('Name', [fig_title_base ' Combined'], 'Color', 'w', ...
        'Position', [1200 + fig_offset, 100 + fig_offset, 500, 400]);
    imagesc(times, freqs, GA_mean);
    axis xy; colormap(gca, 'jet');
    clim(clim_range);
    cb3 = colorbar;
    hold on;
    contour(times, freqs, double(h_mask), [0.5, 0.5], 'k', 'LineWidth', 2);
    title([label_en ' - Combined (黑线=显著边界)'], 'FontSize', 12);
    xlabel('Time (s)'); ylabel('Frequency (Hz)');
    xline(0, 'k--', 'LineWidth', 1.5);
    ylim(plot_freq_lim); xlim(plot_time_lim);
    set(gca, 'YTick', plot_yticks, 'FontSize', 12, 'LineWidth', 1);
    save_name3 = fullfile(save_dir, [fname_base '_3_Combined.png']);
    saveas(f3, save_name3);
end
fprintf('\n全部完成！所有图片和统计结果已保存至: %s\n', save_dir);
