%% === 8脑区 × 2条件 半小提琴图（左右各一半） ===
% 说明：
% 1. 该图适合两个条件做对比，例如 like vs dislike
% 2. 每个脑区一个位置，左半边一个条件，右半边一个条件
% 3. 自动从 HFBA 文件中读取数据
%
% 文件格式示例：
% PT005_2000_like_HFBA.mat
% PT005_2000_dislike_HFBA.mat
%
% mat 文件里应包含变量：HFBA

clear; clc; close all;

%% ===================== 基本参数 =====================
fs = 2000;

root_path = 'D:\颜色审美\test1_基于lzx预处理';
hfba_folder = 'HFBA_all_trial_top4_mid9_bottom4';

subjects = {'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037', ...
            'PT043','PT044','PT046','PT051','PT052','PT053','PT054','PT059'};

%% ===================== 8个脑区 =====================
% 这里改成你真实的文件夹名
roi_folders = { ...
    'Amygdala', ...
    'supramarginal', ...
    'HPC', ...
    'FG', ...
    'PCU', ...
    'OFC', ...
    'ACC', ...
    'INS' ...
};

% 图中显示名称
roi_labels = { ...
    'AMY', ...
    'SMG', ...
    'HPC', ...
    'FG', ...
    'PCU', ...
    'OFC', ...
    'ACC', ...
    'INS' ...
};

%% ===================== 选择两个条件 =====================
% 注意：这种左右各一半的图，只适合两个条件
conditions = {'like', 'dislike'};
condition_labels = {'Like', 'Dislike'};

% 颜色可以改成更接近你示例图的配色
condition_colors = [
    0.78 0.76 0.95;   % 左边：淡紫色
    0.65 0.85 0.55;   % 右边：淡绿色
];

% 左右设置
condition_side = {'left', 'right'};

%% ===================== 指标提取方式 =====================
% 'mean'：取 0~1.5 s 时间窗内平均 HFBA
% 'peak'：取 0~1.5 s 时间窗内峰值 HFBA
metric_mode = 'mean';

% 统计时间窗
stat_win = [0 1.5];

% 你的 epoch：-0.5 ~ 1.5 s，共 4000 点
t = linspace(-0.5, 1.5, 4000);
time_idx = (t >= stat_win(1)) & (t <= stat_win(2));

% 如果 HFBA 原始值是比例（例如 0.03），就转百分比
convert_to_percent = true;

%% ===================== 读数据 =====================
all_values = cell(length(roi_folders), length(conditions));

fprintf('\n========== 开始读取数据 ==========\n');

for ri = 1:length(roi_folders)

    roi_name = roi_folders{ri};
    roi_path = fullfile(root_path, roi_name, hfba_folder);

    fprintf('\n====== ROI: %s ======\n', roi_name);

    if ~exist(roi_path, 'dir')
        warning('路径不存在：%s', roi_path);
        continue;
    end

    for ci = 1:length(conditions)

        cond = conditions{ci};
        values = [];

        fprintf('  条件: %s\n', cond);

        for si = 1:length(subjects)

            sub = subjects{si};
            fname = sprintf('%s_%d_%s_HFBA.mat', sub, fs, cond);
            fpath = fullfile(roi_path, fname);

            if ~isfile(fpath)
                continue;
            end

            S = load(fpath);

            if ~isfield(S, 'HFBA')
                warning('%s 中没有 HFBA 变量，跳过。', fname);
                continue;
            end

            dat = S.HFBA;

            % 保证为 time × feature
            if size(dat,1) < size(dat,2)
                dat = dat';
            end

            if size(dat,1) ~= length(t)
                warning('%s 长度=%d，不等于 %d，跳过。', fname, size(dat,1), length(t));
                continue;
            end

            % 删除全 NaN 列
            dat = dat(:, all(~isnan(dat),1));

            if isempty(dat)
                continue;
            end

            dat_win = dat(time_idx, :);

            switch lower(metric_mode)
                case 'mean'
                    one_value = mean(dat_win(:), 'omitnan');

                case 'peak'
                    curve = mean(dat_win, 2, 'omitnan');
                    one_value = max(curve);

                otherwise
                    error('metric_mode 只能是 mean 或 peak');
            end

            if convert_to_percent
                one_value = one_value * 100;
            end

            values(end+1,1) = one_value;

            fprintf('    纳入: %s | value = %.4f\n', fname, one_value);
        end

        all_values{ri,ci} = values;

        fprintf('    ROI=%s | Cond=%s | N=%d\n', ...
            roi_name, cond, length(values));
    end
end

%% ===================== 绘图 =====================
figure('Color', 'w', 'Position', [100 120 1300 650]);
hold on;

n_roi = length(roi_folders);

half_width = 0.22;       % 半小提琴最大宽度
scatter_jitter = 0.03;   % 散点抖动
box_width = 0.06;        % 箱体宽度

for ri = 1:n_roi

    x0 = ri;   % 每个脑区中心位置

    for ci = 1:2

        y = all_values{ri, ci};

        if isempty(y)
            continue;
        end

        col = condition_colors(ci,:);
        side = condition_side{ci};

        %% --- 1. 画半小提琴 ---
        draw_half_violin(x0, y, half_width, col, 0.70, side);

        %% --- 2. 画散点 ---
        rng(ri*100 + ci);

        switch side
            case 'left'
                x_scatter = x0 - 0.02 - rand(size(y))*scatter_jitter;
            case 'right'
                x_scatter = x0 + 0.02 + rand(size(y))*scatter_jitter;
        end

        scatter(x_scatter, y, ...
            14, ...
            'MarkerFaceColor', col*0.85, ...
            'MarkerEdgeColor', 'none', ...
            'MarkerFaceAlpha', 0.55);

        %% --- 3. 画半箱线图 ---
        draw_half_box(x0, y, box_width, col*0.65, side);

    end
end

%% ===================== 图形美化 =====================
set(gca, ...
    'XTick', 1:n_roi, ...
    'XTickLabel', roi_labels, ...
    'FontSize', 15, ...
    'LineWidth', 1.1, ...
    'TickDir', 'out');

xlim([0.4, n_roi + 0.6]);
box off;
grid off;

ylabel('HFBA change (%)', 'FontSize', 18);

if strcmpi(metric_mode, 'mean')
    title(sprintf('HFBA distribution across 8 ROIs (%.1f–%.1f s mean)', ...
        stat_win(1), stat_win(2)), ...
        'FontSize', 19, 'FontWeight', 'bold');
else
    title(sprintf('HFBA distribution across 8 ROIs (%.1f–%.1f s peak)', ...
        stat_win(1), stat_win(2)), ...
        'FontSize', 19, 'FontWeight', 'bold');
end

%% 图例
h1 = patch(nan, nan, condition_colors(1,:), 'FaceAlpha', 0.7, 'EdgeColor', 'none');
h2 = patch(nan, nan, condition_colors(2,:), 'FaceAlpha', 0.7, 'EdgeColor', 'none');

legend([h1 h2], condition_labels, ...
    'Location', 'northeast', ...
    'Box', 'off', ...
    'FontSize', 13);

%% 保存
out_dir = fullfile(root_path, 'results_picture');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

out_png = fullfile(out_dir, sprintf('HFBA_8ROI_halfviolin_%s_vs_%s_%s.png', ...
    conditions{1}, conditions{2}, metric_mode));
out_fig = fullfile(out_dir, sprintf('HFBA_8ROI_halfviolin_%s_vs_%s_%s.fig', ...
    conditions{1}, conditions{2}, metric_mode));

saveas(gcf, out_png);
savefig(gcf, out_fig);

fprintf('\n图片已保存：\n%s\n%s\n', out_png, out_fig);

%% ===================== 描述统计 =====================
fprintf('\n========== 描述性统计 ==========\n');

for ri = 1:n_roi
    for ci = 1:2

        y = all_values{ri, ci};

        if isempty(y)
            fprintf('%s | %s | 无数据\n', roi_labels{ri}, condition_labels{ci});
            continue;
        end

        fprintf('%s | %s | N=%d | Mean=%.3f | SEM=%.3f | Median=%.3f\n', ...
            roi_labels{ri}, ...
            condition_labels{ci}, ...
            length(y), ...
            mean(y, 'omitnan'), ...
            std(y, 'omitnan')/sqrt(length(y)), ...
            median(y, 'omitnan'));
    end
end

%% =====================================================================
%% =========================== 子函数区 =================================
%% =====================================================================

function draw_half_violin(x0, y, width, color, alpha_val, side)
% side = 'left' or 'right'

    y = y(:);
    y = y(~isnan(y));

    if length(y) < 2
        return;
    end

    try
        [f, yi] = ksdensity(y);
    catch
        error('需要 Statistics and Machine Learning Toolbox 中的 ksdensity 函数。');
    end

    % 归一化密度
    f = f ./ max(f) * width;

    switch lower(side)
        case 'left'
            xv = [x0 - f, repmat(x0, size(f))];
            yv = [yi, fliplr(yi)];

        case 'right'
            xv = [repmat(x0, size(f)), x0 + f];
            yv = [yi, fliplr(yi)];

        otherwise
            error('side 必须是 left 或 right');
    end

    patch(xv, yv, color, ...
        'FaceAlpha', alpha_val, ...
        'EdgeColor', 'none');
end

function draw_half_box(x0, y, box_width, color, side)
% 在半小提琴里叠加一个简化箱线图

    y = y(:);
    y = y(~isnan(y));

    if isempty(y)
        return;
    end

    q1 = prctile(y, 25);
    q2 = prctile(y, 50);
    q3 = prctile(y, 75);

    iqr_val = q3 - q1;
    whisker_low = max(min(y), q1 - 1.5*iqr_val);
    whisker_high = min(max(y), q3 + 1.5*iqr_val);

    switch lower(side)
        case 'left'
            x1 = x0 - box_width;
            x2 = x0;
            xm = x0 - box_width/2;

        case 'right'
            x1 = x0;
            x2 = x0 + box_width;
            xm = x0 + box_width/2;

        otherwise
            error('side 必须是 left 或 right');
    end

    % 箱体
    patch([x1 x2 x2 x1], [q1 q1 q3 q3], color, ...
        'FaceAlpha', 0.95, ...
        'EdgeColor', 'none');

    % 中位数线
    plot([x1 x2], [q2 q2], 'Color', 'w', 'LineWidth', 1.3);

    % whisker
    plot([xm xm], [whisker_low q1], 'Color', color*0.7, 'LineWidth', 1.0);
    plot([xm xm], [q3 whisker_high], 'Color', color*0.7, 'LineWidth', 1.0);

    % whisker 横线
    plot([xm-box_width*0.18, xm+box_width*0.18], [whisker_low whisker_low], ...
        'Color', color*0.7, 'LineWidth', 1.0);
    plot([xm-box_width*0.18, xm+box_width*0.18], [whisker_high whisker_high], ...
        'Color', color*0.7, 'LineWidth', 1.0);
end