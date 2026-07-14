%% === 多被试 × 四脑区 × 单条件 HFBA 对比图 ===
clear; clc;

%% ===== 参数 =====
fs = 2000;
cond = 'dislike';     % like / neutral / dislike
smooth_w = 200;

%% ===== 四脑区路径 =====
roi_list = { ...
    'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\HPC\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\ACC\HFBA_all_trial_top4_mid9_bottom4\', ...
};

roi_names = {'杏仁核', '缘上回', '海马', '梭状回'};

roi_colors = { ...
    [0.2 0.4 0.8], ...   % 杏仁核 蓝色
    [0.8 0.2 0.2], ...   % 缘上回 红色
    [0.2 0.6 0.3], ...   % 海马 绿色
    [1.0 0.5 0.0], ...   % 梭状回 橙色
};

%% ===== 被试列表 =====
subjects = {'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037', ...
            'PT043','PT044','PT046','PT051','PT052','PT053','PT054','PT059'};

%% ===== 时间轴 =====
t = linspace(-0.5, 1.5, 4000);

%% ===== 创建图形 =====
figure('Color','w','Position',[150 150 1100 620]); 
hold on;

peak_info = struct();

%% =====================================================================
%% ====================== 主循环：逐脑区绘制 =============================
%% =====================================================================

for ri = 1:length(roi_list)

    roi_path  = roi_list{ri};
    roi_label = roi_names{ri};
    col       = roi_colors{ri};
    group_mat = [];   

    fprintf('\n====== ROI: %s ======\n', roi_label);

    %% --- 1. 读取每个被试的数据 ---
    for si = 1:length(subjects)

        sub = subjects{si};
        fname = sprintf('%s_%d_%s_HFBA.mat', sub, fs, cond);
        fpath = fullfile(roi_path, fname);

        if ~isfile(fpath)
            fprintf('  跳过：%s 不存在\n', fname);
            continue;
        end

        S = load(fpath);

        if ~isfield(S, 'HFBA')
            warning('%s 中没有 HFBA 变量，跳过。', fname);
            continue;
        end

        dat = S.HFBA;

        % 保证格式为 Time × Channel 或 Time × Trial
        if size(dat,1) < size(dat,2)
            dat = dat';
        end

        % 删除全 NaN 的列
        dat = dat(:, all(~isnan(dat)));

        if isempty(dat)
            fprintf('  跳过：%s 数据为空\n', fname);
            continue;
        end

        % 每个被试先对通道或 trial 求平均
        % 注意：如果 HFBA 已经在 Step 5 中除以 100，这里乘 100 用于画百分比
        roi_curve = mean(dat, 2, 'omitnan') * 100;

        % 防止长度不一致
        if length(roi_curve) ~= length(t)
            warning('%s 长度为 %d，不等于时间轴长度 %d，跳过。', ...
                fname, length(roi_curve), length(t));
            continue;
        end

        group_mat(:, end+1) = roi_curve;

        fprintf('  已纳入：%s\n', fname);
    end

    %% --- 2. 计算组平均与 SEM ---
    Nsub = size(group_mat, 2);

    if Nsub == 0
        warning('ROI %s 没有有效被试数据，跳过绘图。', roi_label);
        continue;
    end

    raw_mean = mean(group_mat, 2, 'omitnan');
    sem_curve = std(group_mat, 0, 2, 'omitnan') ./ sqrt(Nsub);

    smooth_mean = smoothdata(raw_mean, 'movmean', smooth_w);
    smooth_sem  = smoothdata(sem_curve, 'movmean', smooth_w);

    %% --- 3. 绘制 SEM 阴影 ---
    x_fill = [t, fliplr(t)];
    y_fill = [(smooth_mean + smooth_sem)', fliplr((smooth_mean - smooth_sem)')];

    fill(x_fill, y_fill, col, ...
        'FaceAlpha', 0.13, ...
        'EdgeColor', 'none', ...
        'HandleVisibility', 'off');

    %% --- 4. 绘制平均曲线 ---
    plot(t, smooth_mean, ...
        'Color', col, ...
        'LineWidth', 2.5, ...
        'DisplayName', sprintf('%s, n=%d', roi_label, Nsub));

    %% --- 5. 自动寻找刺激后峰值 ---
    search_range = (t >= 0 & t <= 1.5);
    curve_seg = smooth_mean(search_range);

    [peak_amp, rel_idx] = max(curve_seg);

    all_indices = find(search_range);
    peak_time = t(all_indices(rel_idx));

    xline(peak_time, '-', ...
        'Color', col, ...
        'LineWidth', 1.1, ...
        'HandleVisibility','off');

    %% --- 6. 峰值文本标注 ---
    text_y_offset = 0.5 + (ri-1) * 0.9;

    text(peak_time, peak_amp + text_y_offset, ...
        sprintf('%s\n%.1f%%, %.2fs', roi_label, peak_amp, peak_time), ...
        'Color', col, ...
        'FontSize', 12, ...
        'FontWeight', 'bold', ...
        'HorizontalAlignment','center', ...
        'BackgroundColor', 'w', ...
        'EdgeColor', 'none');

    %% --- 7. 保存峰值信息 ---
    peak_info(ri).roi = roi_label;
    peak_info(ri).Nsub = Nsub;
    peak_info(ri).peak_amp = peak_amp;
    peak_info(ri).peak_time = peak_time;

    fprintf('ROI=%s | N=%d | Peak=%.2f%% | Time=%.3fs\n', ...
        roi_label, Nsub, peak_amp, peak_time);
end

%% =====================================================================
%% =========================== 图形美化 =================================
%% =====================================================================

xline(0, '--k', 'Stimulus on', ...
    'LineWidth', 1.2, ...
    'FontSize', 16, ...
    'HandleVisibility','off');

yline(0, '--k', 'HandleVisibility','off');

xlabel('Time (s)', 'FontSize', 20);
ylabel('HFBA % change', 'FontSize', 20);

title(sprintf('%s condition: HFBA responses across four ROIs', cond), ...
    'FontSize', 20, ...
    'FontWeight', 'bold');

legend('show', ...
    'Location', 'northeast', ...
    'FontSize', 13, ...
    'Box', 'off');

grid off;

set(gca, ...
    'FontSize', 18, ...
    'TickDir', 'out', ...
    'LineWidth', 1.2);

xlim([-0.5 1.5]);
box off;

%% ===== 输出峰值信息 =====
fprintf('\n====== 峰值统计结果 ======\n');
for ri = 1:length(peak_info)
    fprintf('%s | N=%d | Peak=%.2f%% | Time=%.3fs\n', ...
        peak_info(ri).roi, ...
        peak_info(ri).Nsub, ...
        peak_info(ri).peak_amp, ...
        peak_info(ri).peak_time);
end