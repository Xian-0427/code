%% ============================================================
% 多频段 PLV 统计
%   - 频段：delta / theta / alpha / beta
%   - 比较：like vs dislike / like vs neutral / dislike vs neutral
%   - 统计：paired cluster-based permutation (Maris & Oostenveld, 2007)
%   - 显著标注：论文风格黑横线（画在曲线之上）
%
%  作者：ChatGPT + wjm
%% ============================================================
clear; clc;

%% ===== 路径 & 被试/条件配置 =====
path_in = 'D:\颜色审美\test1_基于lzx预处理\PLV_Amyg_SMG_trialPLV\';  % ← 如果你路径不同，改这里

subjects = {'csy','wds','lqf','hy','slt','zyh','tjm','ljx','lyl'};
conds    = {'like','neutral','dislike'};
cond_cn  = {'喜欢','中性','不喜欢'};   % 对应上面的顺序

% 频段列表（跟 Step4 里一致）
freq_bands = {
    'delta', [1 3];
    'theta', [4 7];
    'alpha', [8 12];
    'beta',  [13 20]
};
freq_labels = {'δ (1–3 Hz)','θ (4–7 Hz)','α (8–12 Hz)','β (13–20 Hz)'};

% permutation 参数
n_perm = 2000;
cluster_alpha = 0.05;

% 三比较
pairs = {
    'like',    'dislike';
    'like',    'neutral';
    'dislike', 'neutral'
};
pair_labels = {
    '喜欢 vs 不喜欢';
    '喜欢 vs 中性';
    '不喜欢 vs 中性'
};

%% ============================================================
% STEP 1：读取所有被试的多频段 PLV
%   PLV_all.(band).(cond) = [nSub × T]
%   time_band.(band)      = [1 × T]
%% ============================================================
fprintf('\n===== 读取所有被试的多频段 PLV =====\n');

PLV_all   = struct();
time_band = struct();

for fi = 1:size(freq_bands,1)
    band_name = freq_bands{fi,1};
    for ci = 1:length(conds)
        PLV_all.(band_name).(conds{ci}) = [];
    end
end

for si = 1:length(subjects)
    sub = subjects{si};
    fprintf('\n--- 被试 %s ---\n', sub);

    for ci = 1:length(conds)
        cond = conds{ci};

        fname = sprintf('%s_%s_PLV_bands_DS.mat', sub, cond);
        fpath = fullfile(path_in, fname);
        if ~isfile(fpath)
            warning('  ⚠ 缺少文件：%s', fpath);
            continue;
        end

        S = load(fpath);   % 里面有 out.delta / out.theta / ...

        for fi = 1:size(freq_bands,1)
            band_name = freq_bands{fi,1};

            if ~isfield(S.out, band_name)
                warning('  ⚠ %s-%s 中缺少频段 %s', sub, cond, band_name);
                continue;
            end

            plv = S.out.(band_name).PLV_t_mean(:)';  % 1×T
            t   = S.out.(band_name).time(:)';        % 1×T

            % 首次遇到该频段时记录时间轴
            if ~isfield(time_band, band_name) || isempty(time_band.(band_name))
                time_band.(band_name) = t;
            else
                % 简单检查长度一致（不强制完全相等）
                if length(time_band.(band_name)) ~= length(t)
                    warning('  ⚠ %s-%s %s 时间长度不一致，跳过该被试', sub, cond, band_name);
                    continue;
                end
            end

            % 追加一行
            PLV_all.(band_name).(cond) = [PLV_all.(band_name).(cond); plv];
        end
    end
end

fprintf('\n🎯 多频段 PLV 数据读取完毕\n');


%% ============================================================
% STEP 2：定义 cluster-based permutation 函数
%% ============================================================
function [sig_mask, info] = cluster_permutation(x, y, n_perm, cluster_alpha)

% x,y: [sub × time]，要求是 paired design

n_sub = size(x,1);
if n_sub < 2
    warning('被试数 < 2，无法做 t 检验');
    sig_mask = zeros(1, size(x,2));
    info.p = NaN;
    info.t_obs = [];
    info.cluster_mask = zeros(1, size(x,2));
    return;
end

[~,~,~,stats] = ttest(x, y);  
t_obs = stats.tstat;          % 1×T

% 阈值
th = tinv(1 - cluster_alpha, n_sub-1);
cluster_mask = abs(t_obs) > th;

% 观测 cluster 质量
clusters = bwconncomp(cluster_mask);
cluster_sums = zeros(1, clusters.NumObjects);
for c = 1:clusters.NumObjects
    cluster_sums(c) = sum(abs(t_obs(clusters.PixelIdxList{c})));
end
if isempty(cluster_sums)
    max_obs = 0;
else
    max_obs = max(cluster_sums);
end

% permutation 分布
max_perm = zeros(1, n_perm);

for p = 1:n_perm
    flip_sign = (rand(n_sub,1) > 0.5)*2 - 1;   % ±1
    x_p = x .* flip_sign;
    y_p = y;

    [~,~,~,stats_p] = ttest(x_p, y_p);
    t_perm = stats_p.tstat;

    mask_p = abs(t_perm) > th;
    cc = bwconncomp(mask_p);

    if cc.NumObjects > 0
        tmp = zeros(1, cc.NumObjects);
        for c = 1:cc.NumObjects
            tmp(c) = sum(abs(t_perm(cc.PixelIdxList{c})));
        end
        max_perm(p) = max(tmp);
    end
end

pval = mean(max_perm >= max_obs);

sig_mask = cluster_mask .* (pval < 0.05);

info.p = pval;
info.t_obs = t_obs;
info.cluster_mask = cluster_mask;

end


%% ============================================================
% STEP 3：多频段 × 三比较 + 黑横线显著窗 绘图
%% ============================================================
fprintf('\n===== 开始 多频段 × 三比较 cluster-based permutation =====\n');

for fi = 1:size(freq_bands,1)
    band_name  = freq_bands{fi,1};
    band_label = freq_labels{fi};
    time       = time_band.(band_name);

    fprintf('\n================ 频段：%s ================\n', band_label);

    for pi = 1:size(pairs,1)
        condA = pairs{pi,1};
        condB = pairs{pi,2};

        label_pair = pair_labels{pi};
        fprintf('\n--- %s / 频段 %s ---\n', label_pair, band_label);

        A = PLV_all.(band_name).(condA);   % [sub × T]
        B = PLV_all.(band_name).(condB);

        if isempty(A) || isempty(B)
            warning('  ⚠ %s 频段 %s 数据为空，跳过', band_label, label_pair);
            continue;
        end

        % 为保险起见：两边被试数不同就裁成一样多（这里假定顺序一致）
        nA = size(A,1); nB = size(B,1);
        n_sub = min(nA, nB);
        A = A(1:n_sub,:);
        B = B(1:n_sub,:);

        % ---- cluster-based permutation ----
        [sig_mask, info] = cluster_permutation(A, B, n_perm, cluster_alpha);
        fprintf('  → 显著簇 p = %.4f\n', info.p);

        % ---- 计算均值 ± SEM ----
        muA = mean(A,1,'omitnan');
        seA = std(A,0,1,'omitnan')/sqrt(n_sub);
        muB = mean(B,1,'omitnan');
        seB = std(B,0,1,'omitnan')/sqrt(n_sub);

        % ---- 绘图 ----
        figure('Color','w'); hold on;

        % 条件中文标签
        labA = cond_cn{strcmp(conds,condA)};
        labB = cond_cn{strcmp(conds,condB)};

        shadedErrorBar(time, muA, seA, {'Color',[0.2 0.4 0.8],'LineWidth',2});
        shadedErrorBar(time, muB, seB, {'Color',[0.8 0.2 0.2],'LineWidth',2});

        % ---- 论文式黑横线显著窗 ----
        y_max = max([muA+seA muB+seB]);
        y_line = y_max + 0.02;   % 横线高度

        sig_idx = find(sig_mask > 0);
        if ~isempty(sig_idx)
            cc = bwconncomp(sig_mask > 0);
            for c = 1:cc.NumObjects
                idx = cc.PixelIdxList{c};
                t_start = time(idx(1));
                t_end   = time(idx(end));

                % 画黑横线
                plot([t_start t_end], [y_line y_line], 'k-', 'LineWidth',4);
                fprintf('    ✔ 显著时间窗: %.3f s ~ %.3f s\n', t_start, t_end);
            end
        else
            fprintf('    ⚠ 无显著时间窗\n');
        end

        xlabel('时间 (s)');
        ylabel('PLV');
        title(sprintf('%s  |  %s  (p = %.4f)', label_pair, band_label, info.p));
        legend(labA, labB, 'Location','Best');
        grid on;

    end
end

fprintf('\n🎯 多频段 × 三比较 统计与绘图完成！\n');


%% ============================================================
% STEP 4：内置 shadedErrorBar（不依赖外部工具箱）
%% ============================================================
function h = shadedErrorBar(x, y, err, lineProps)

x   = x(:)'; 
y   = y(:)';
err = err(:)';

if numel(err)==1
    err = repmat(err, size(y));
end

y_upper = y + err;
y_lower = y - err;

hold on;
fill([x fliplr(x)], [y_upper fliplr(y_lower)], ...
     [0.7 0.7 0.7], 'FaceAlpha',0.3, 'EdgeColor','none');

if nargin > 3 && ~isempty(lineProps)
    h = plot(x, y, lineProps{:});
else
    h = plot(x, y, 'k', 'LineWidth',1.5);
end

end