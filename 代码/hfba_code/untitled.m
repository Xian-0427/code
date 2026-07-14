%% ==========================================================
%  HFBA_8ROI_Pearson_Coupling_Group.m
%
%  功能：
%  1. 对 8 个 ROI 的 HFBA 时间序列两两做 Pearson 相关
%  2. 每个被试、每个条件生成 8×8 coupling matrix
%  3. 组水平对每条边做 t-test
%  4. FDR 校正后画显著 ROI coupling network
%
%  适用于：
%  like / neutral / dislike 三条件
%  8 ROI: ACC, DLPFC, IN, SMG, lOFC, mOFC, AMY, HPC
%
%  作者：ChatGPT
% ==========================================================

clear; clc; close all;

%% ===================== 1. 基本参数 =====================

fs = 2000;                       % 你的 HFBA 采样率
epoch_win = [-0.5 1.5];           % epoch 时间范围
analysis_win = [0 1.5];           % 做 Pearson 的时间窗

conditions = {'like','neutral','dislike'};

subjects = { ...
    'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037', ...
    'PT043','PT044','PT046','PT051','PT052','PT053','PT054','PT059'};

roi_names = {'ACC','FG','INS','SMG','OFC','PCU','AMY','HPC'};
n_roi = numel(roi_names);

% ===== 修改成你自己的 8 个 ROI HFBA 文件夹 =====
roi_dirs = { ...
    'D:\颜色审美\test1_基于lzx预处理\ACC\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\FG\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\INS\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\OFC\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\PCU\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\HPC\HFBA_all_trial_top4_mid9_bottom4\', ...
};

save_dir = 'D:\颜色审美\多脑区分析\HFBA_Pearson_8ROI';
if ~exist(save_dir, 'dir')
    mkdir(save_dir);
end

alpha = 0.05;
use_abs_r_for_strength = false;   % false: 保留正负相关；true: 只看相关强度

%% ===================== 2. 时间索引 =====================

n_time_total = round((epoch_win(2) - epoch_win(1)) * fs) + 1;
time_vec = linspace(epoch_win(1), epoch_win(2), n_time_total);

idx_t = time_vec >= analysis_win(1) & time_vec <= analysis_win(2);

fprintf('分析时间窗: %.2f ~ %.2f s, 点数 = %d\n', ...
    analysis_win(1), analysis_win(2), sum(idx_t));

%% ===================== 3. 预分配结果 =====================

n_subj = numel(subjects);
n_cond = numel(conditions);

% corr_all: subject × condition × ROI × ROI
corr_all = nan(n_subj, n_cond, n_roi, n_roi);

% z_all: Fisher-z transformed correlation
z_all = nan(n_subj, n_cond, n_roi, n_roi);

%% ===================== 4. 被试 × 条件 × ROI 读取 HFBA 并相关 =====================

for si = 1:n_subj

    subj = subjects{si};
    fprintf('\n==============================\n');
    fprintf('被试: %s\n', subj);

    for ci = 1:n_cond

        cond = conditions{ci};
        fprintf('  条件: %s\n', cond);

        roi_ts = nan(n_roi, sum(idx_t));

        for ri = 1:n_roi

            roi_dir = roi_dirs{ri};
            roi_name = roi_names{ri};

            hfba_ts = load_roi_hfba_timeseries(roi_dir, subj, cond, fs, epoch_win, idx_t);

            if isempty(hfba_ts)
                fprintf('    缺失: %-6s | %s | %s\n', roi_name, subj, cond);
                continue;
            end

            roi_ts(ri, :) = hfba_ts(:)';

        end

        % ===== 对 8 个 ROI 两两 Pearson 相关 =====
        for i = 1:n_roi
            for j = 1:n_roi

                x = roi_ts(i, :);
                y = roi_ts(j, :);

                if all(isnan(x)) || all(isnan(y))
                    continue;
                end

                valid_idx = ~isnan(x) & ~isnan(y);

                if sum(valid_idx) < 20
                    continue;
                end

                r = corr(x(valid_idx)', y(valid_idx)', 'type', 'Pearson');

                if use_abs_r_for_strength
                    r = abs(r);
                end

                corr_all(si, ci, i, j) = r;

                % Fisher z transform
                r_clip = max(min(r, 0.999999), -0.999999);
                z_all(si, ci, i, j) = atanh(r_clip);

            end
        end

    end
end

%% ===================== 5. 组水平统计 =====================

edge_list = {};
edge_i = [];
edge_j = [];

for i = 1:n_roi
    for j = i+1:n_roi
        edge_list{end+1, 1} = [roi_names{i}, '-', roi_names{j}];
        edge_i(end+1, 1) = i;
        edge_j(end+1, 1) = j;
    end
end

n_edge = numel(edge_list);

group_mean_r = nan(n_cond, n_edge);
group_mean_z = nan(n_cond, n_edge);
tval_all = nan(n_cond, n_edge);
pval_all = nan(n_cond, n_edge);
qval_all = nan(n_cond, n_edge);
sig_all = false(n_cond, n_edge);
n_eff_all = nan(n_cond, n_edge);

for ci = 1:n_cond

    p_temp = nan(n_edge, 1);

    for ei = 1:n_edge

        i = edge_i(ei);
        j = edge_j(ei);

        z_edge = squeeze(z_all(:, ci, i, j));
        z_edge = z_edge(~isnan(z_edge));

        n_eff_all(ci, ei) = numel(z_edge);

        if numel(z_edge) < 3
            continue;
        end

        [~, p, ~, stats] = ttest(z_edge, 0);

        mean_z = mean(z_edge, 'omitnan');
        mean_r = tanh(mean_z);

        group_mean_z(ci, ei) = mean_z;
        group_mean_r(ci, ei) = mean_r;
        tval_all(ci, ei) = stats.tstat;
        pval_all(ci, ei) = p;
        p_temp(ei) = p;

    end

    q_temp = fdr_bh_local(p_temp);
    qval_all(ci, :) = q_temp;
    sig_all(ci, :) = q_temp < alpha;

    fprintf('\n条件 %s: 显著边数 = %d / %d\n', ...
        conditions{ci}, sum(sig_all(ci, :)), n_edge);

end

%% ===================== 6. 保存 edge 统计表 =====================

T = table();

for ci = 1:n_cond
    for ei = 1:n_edge

        new_row = table();
        new_row.condition = string(conditions{ci});
        new_row.edge = string(edge_list{ei});
        new_row.roi1 = string(roi_names{edge_i(ei)});
        new_row.roi2 = string(roi_names{edge_j(ei)});
        new_row.mean_r = group_mean_r(ci, ei);
        new_row.mean_z = group_mean_z(ci, ei);
        new_row.t_value = tval_all(ci, ei);
        new_row.p_value = pval_all(ci, ei);
        new_row.q_fdr = qval_all(ci, ei);
        new_row.significant = sig_all(ci, ei);
        new_row.n_subject = n_eff_all(ci, ei);

        T = [T; new_row];

    end
end

out_csv = fullfile(save_dir, 'HFBA_8ROI_Pearson_group_edges_FDR.csv');
writetable(T, out_csv);

save(fullfile(save_dir, 'HFBA_8ROI_Pearson_group_results.mat'), ...
    'corr_all', 'z_all', 'group_mean_r', 'group_mean_z', ...
    'tval_all', 'pval_all', 'qval_all', 'sig_all', ...
    'roi_names', 'conditions', 'subjects', 'edge_list', 'edge_i', 'edge_j');

fprintf('\n统计结果已保存:\n%s\n', out_csv);

%% ===================== 7. 画三条件显著网络图 =====================

% 手动设置 8 个 ROI 的二维坐标，尽量接近你给的图
node_xy = [
    0.45 0.92;   % ACC
    0.12 0.65;   % DLPFC
    0.28 0.52;   % IN
    0.75 0.58;   % SMG
    0.15 0.38;   % lOFC
    0.42 0.32;   % mOFC
    0.50 0.12;   % AMY
    0.72 0.18;   % HPC
];

fig = figure('Color','w','Position',[100 100 1600 520]);

max_abs_r = max(abs(group_mean_r(sig_all)), [], 'all', 'omitnan');
if isempty(max_abs_r) || isnan(max_abs_r) || max_abs_r == 0
    max_abs_r = 0.4;
end

max_abs_r = max(max_abs_r, 0.4);

for ci = 1:n_cond

    subplot(1, n_cond, ci);
    hold on;

    title_name = conditions{ci};
    title(title_name, 'FontSize', 16, 'FontWeight', 'bold');

    axis equal;
    axis off;

    % ===== 画显著边 =====
    for ei = 1:n_edge

        if ~sig_all(ci, ei)
            continue;
        end

        i = edge_i(ei);
        j = edge_j(ei);

        r_val = group_mean_r(ci, ei);

        x1 = node_xy(i, 1);
        y1 = node_xy(i, 2);
        x2 = node_xy(j, 1);
        y2 = node_xy(j, 2);

        edge_color = r_to_color(r_val, max_abs_r);
        edge_width = 1.0 + 6.0 * abs(r_val) / max_abs_r;

        plot([x1 x2], [y1 y2], '-', ...
            'Color', edge_color, ...
            'LineWidth', edge_width);

    end

    % ===== 画节点 =====
    for ri = 1:n_roi

        x = node_xy(ri, 1);
        y = node_xy(ri, 2);

        scatter(x, y, 950, 'w', ...
            'filled', ...
            'MarkerEdgeColor', [0.35 0.35 0.35], ...
            'LineWidth', 2);

        text(x, y, roi_names{ri}, ...
            'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'middle', ...
            'FontSize', 11, ...
            'FontWeight', 'bold');

    end

    text(0.02, 0.97, sprintf('significant edges: %d', sum(sig_all(ci, :))), ...
        'Units', 'normalized', ...
        'FontSize', 11, ...
        'HorizontalAlignment', 'left');

    xlim([0 0.95]);
    ylim([0 1.02]);

end

% ===== 添加 colorbar =====
colormap(redblue_colormap(256));
caxis([-max_abs_r max_abs_r]);

cb = colorbar('Position', [0.93 0.18 0.018 0.64]);
cb.Label.String = 'Pearson correlation';
cb.Label.FontSize = 12;

sgtitle('Condition-specific significant ROI coupling based on HFBA Pearson correlation (FDR q < 0.05)', ...
    'FontSize', 18, 'FontWeight', 'bold');

out_fig_png = fullfile(save_dir, 'HFBA_8ROI_Pearson_significant_network.png');
out_fig_fig = fullfile(save_dir, 'HFBA_8ROI_Pearson_significant_network.fig');

saveas(fig, out_fig_png);
saveas(fig, out_fig_fig);

fprintf('\n网络图已保存:\n%s\n', out_fig_png);

%% ===================== 8. 分条件保存 8×8 平均矩阵 =====================

for ci = 1:n_cond

    mat_r = nan(n_roi, n_roi);
    mat_sig = zeros(n_roi, n_roi);

    for ei = 1:n_edge
        i = edge_i(ei);
        j = edge_j(ei);

        mat_r(i, j) = group_mean_r(ci, ei);
        mat_r(j, i) = group_mean_r(ci, ei);

        mat_sig(i, j) = sig_all(ci, ei);
        mat_sig(j, i) = sig_all(ci, ei);
    end

    for ri = 1:n_roi
        mat_r(ri, ri) = 1;
    end

    Tmat = array2table(mat_r, 'VariableNames', roi_names, 'RowNames', roi_names);
    Tsig = array2table(mat_sig, 'VariableNames', roi_names, 'RowNames', roi_names);

    writetable(Tmat, fullfile(save_dir, ['mean_r_matrix_', conditions{ci}, '.csv']), ...
        'WriteRowNames', true);

    writetable(Tsig, fullfile(save_dir, ['sig_matrix_', conditions{ci}, '.csv']), ...
        'WriteRowNames', true);

end

fprintf('\n全部完成。\n');

%% ==========================================================
%                    Local functions
% ==========================================================

function hfba_ts = load_roi_hfba_timeseries(roi_dir, subj, cond, fs, epoch_win, idx_t)

    hfba_ts = [];

    if ~exist(roi_dir, 'dir')
        warning('ROI 文件夹不存在: %s', roi_dir);
        return;
    end

    % 优先找同时包含 subject 和 condition 的 mat 文件
    files = dir(fullfile(roi_dir, ['*', subj, '*', cond, '*.mat']));

    % 如果找不到，则只按 subject 找
    if isempty(files)
        files = dir(fullfile(roi_dir, ['*', subj, '*.mat']));
    end

    if isempty(files)
        return;
    end

    file_path = fullfile(files(1).folder, files(1).name);
    S = load(file_path);

    % 从 mat 中自动寻找该条件的 HFBA 数组
    X = extract_condition_array(S, cond);

    if isempty(X)
        return;
    end

    % 将 HFBA 统一压缩成 1 × time
    ts = reduce_hfba_to_timeseries(X);

    if isempty(ts)
        return;
    end

    ts = ts(:)';

    % 如果长度和 epoch 时间长度不同，自动裁剪/插值到理论长度
    n_time_expected = round((epoch_win(2) - epoch_win(1)) * fs) + 1;

    if numel(ts) ~= n_time_expected
        % 如果数据长度不同，则直接按比例构造时间轴后截取
        old_t = linspace(epoch_win(1), epoch_win(2), numel(ts));
        new_t = linspace(epoch_win(1), epoch_win(2), n_time_expected);
        ts = interp1(old_t, ts, new_t, 'linear', 'extrap');
    end

    hfba_ts = ts(idx_t);

    % 去除整体均值，避免慢漂移影响 Pearson
    hfba_ts = hfba_ts - mean(hfba_ts, 'omitnan');

end


function X = extract_condition_array(S, cond)

    X = [];

    fns = fieldnames(S);

    % 常见字段名优先
    candidate_names = { ...
        cond, ...
        ['hfba_', cond], ...
        [cond, '_hfba'], ...
        ['HFBA_', cond], ...
        [cond, '_HFBA'], ...
        ['data_', cond], ...
        [cond, '_data'], ...
        ['trial_', cond], ...
        [cond, '_trial'] ...
    };

    for k = 1:numel(candidate_names)
        name = candidate_names{k};
        if isfield(S, name)
            if isnumeric(S.(name))
                X = S.(name);
                return;
            end
        end
    end

    % 如果没有标准字段名，自动搜索包含 condition 的数值字段
    for k = 1:numel(fns)
        fn = fns{k};
        if contains(lower(fn), lower(cond)) && isnumeric(S.(fn))
            X = S.(fn);
            return;
        end
    end

    % 如果 mat 里只有一个主要数值变量，就用它
    numeric_fields = {};
    for k = 1:numel(fns)
        if isnumeric(S.(fns{k})) && numel(S.(fns{k})) > 100
            numeric_fields{end+1} = fns{k};
        end
    end

    if numel(numeric_fields) == 1
        X = S.(numeric_fields{1});
    end

end


function ts = reduce_hfba_to_timeseries(X)

    ts = [];

    X = double(X);
    X = squeeze(X);

    if isempty(X)
        return;
    end

    dims = size(X);

    if isvector(X)
        ts = X(:)';
        return;
    end

    % 目标：无论 X 是 trial×time、time×trial、channel×time×trial，
    % 都压缩成 1×time。
    %
    % 判断原则：
    % 时间维通常是最长的，尤其 fs=2000、epoch=2s 时大约 4001 点。

    [~, time_dim] = max(dims);

    % 把时间维放到第 1 维
    perm_order = 1:ndims(X);
    perm_order([1, time_dim]) = perm_order([time_dim, 1]);
    Xp = permute(X, perm_order);

    Xp = reshape(Xp, size(Xp, 1), []);

    % 对非时间维平均，得到 time × 1
    ts = mean(Xp, 2, 'omitnan')';

end


function q = fdr_bh_local(p)

    q = nan(size(p));

    valid = ~isnan(p);
    p_valid = p(valid);

    if isempty(p_valid)
        return;
    end

    [p_sorted, sort_idx] = sort(p_valid(:));
    m = numel(p_sorted);

    q_sorted = p_sorted .* m ./ (1:m)';

    % 保证单调性
    for i = m-1:-1:1
        q_sorted(i) = min(q_sorted(i), q_sorted(i+1));
    end

    q_valid = nan(size(p_valid));
    q_valid(sort_idx) = q_sorted;

    q(valid) = q_valid;

end


function color = r_to_color(r, max_abs_r)

    r = max(min(r / max_abs_r, 1), -1);

    if r >= 0
        % 正相关：红色
        white = [1 1 1];
        red = [0.75 0.05 0.05];
        color = white * (1 - r) + red * r;
    else
        % 负相关：蓝色
        r = abs(r);
        white = [1 1 1];
        blue = [0.05 0.25 0.65];
        color = white * (1 - r) + blue * r;
    end

end


function cmap = redblue_colormap(n)

    if nargin < 1
        n = 256;
    end

    bottom = [0.05 0.25 0.65];
    middle = [1 1 1];
    top = [0.75 0.05 0.05];

    n1 = floor(n / 2);
    n2 = n - n1;

    cmap1 = [linspace(bottom(1), middle(1), n1)', ...
             linspace(bottom(2), middle(2), n1)', ...
             linspace(bottom(3), middle(3), n1)'];

    cmap2 = [linspace(middle(1), top(1), n2)', ...
             linspace(middle(2), top(2), n2)', ...
             linspace(middle(3), top(3), n2)'];

    cmap = [cmap1; cmap2];

end