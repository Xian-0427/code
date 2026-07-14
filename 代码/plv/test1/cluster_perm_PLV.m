%% === 三条件 × time 的 cluster-based permutation (Maris & Oostenveld 风格) ===
% 条件: like / neutral / dislike
% 指标: 杏仁核 ↔ 缘上回 低频 PLV(t)
clear; clc;

%% ===== 基本参数 =====
conds   = {'like','dislike'};
nCond   = numel(conds);
alpha_cluster = 0.05;   % 形成簇的单点阈值 (例如 p<0.05)
alpha_sig     = 0.05;   % 簇级显著性
n_perm        = 1000;   % permutation 次数（可根据机器性能调整）

%% ===== 路径 =====
path_plv = 'D:\颜色审美\test1_基于lzx预处理\PLV_Amyg_SMG\';

%% ===== (1) 收集被试列表 & 找到有三条件的被试 =====
files = dir(fullfile(path_plv, '*_PLV_Amyg_SMG.mat'));

% 从文件名提取短名
all_subs = {};
for i = 1:length(files)
    fname = files(i).name;
    tok = regexp(fname, '^([a-zA-Z]+)_', 'tokens', 'once');
    if ~isempty(tok)
        all_subs{end+1} = tok{1};
    end
end
cands = unique(all_subs);

validSubs = {};
for i = 1:numel(cands)
    sub = cands{i};
    ok = true;
    for ci = 1:nCond
        patt = fullfile(path_plv, sprintf('%s_%s_PLV_Amyg_SMG.mat', sub, conds{ci}));
        if ~isfile(patt)
            ok = false;
            break;
        end
    end
    if ok
        validSubs{end+1} = sub;
    end
end

nSubj = numel(validSubs);
fprintf('✅ 有三条件 PLV 的被试数: %d\n', nSubj);
if nSubj < 3
    error('被试太少，无法做 cluster-based permutation。');
end

%% ===== (2) 构造数据矩阵 Y(s, c, t) =====
% 先加载第一个被试，获取时间轴长度
S0 = load(fullfile(path_plv, sprintf('%s_%s_PLV_Amyg_SMG.mat', ...
    validSubs{1}, conds{1})));
T  = numel(S0.out.time);
time = S0.out.time(:);

Y = zeros(nSubj, nCond, T);   % Y(subject, condition, time)

for si = 1:nSubj
    sub = validSubs{si};
    fprintf('加载被试 %s\n', sub);
    for ci = 1:nCond
        cond = conds{ci};
        fname = fullfile(path_plv, sprintf('%s_%s_PLV_Amyg_SMG.mat', sub, cond));
        S = load(fname);
        plv_t = S.out.PLV_t_mean(:);
        if numel(plv_t) ~= T
            error('时间点数不一致: %s (%d vs %d)', fname, numel(plv_t), T);
        end
        Y(si, ci, :) = plv_t;
    end
end

%% ===== (3) 真实数据下每个时间点的 F 统计量 =====
df1 = nCond - 1;
df2 = (nSubj - 1) * (nCond - 1);

F_obs = zeros(1, T);

for ti = 1:T
    % Y_sc: [nSubj × nCond]
    Y_sc = squeeze(Y(:, :, ti));  % 每个时间点做一次重复测量 ANOVA

    % 计算重复测量的一般 ANOVA F (between-condition / error)
    grand_mean = mean(Y_sc(:));
    cond_mean  = mean(Y_sc, 1);        % 1 × C
    subj_mean  = mean(Y_sc, 2);        % S × 1

    SS_cond = nSubj * sum( (cond_mean - grand_mean).^2 );
    SS_subj = nCond * sum( (subj_mean - grand_mean).^2 );

    % 误差项: 剩余部分
    resid = Y_sc - cond_mean - subj_mean + grand_mean;  % S×C
    SS_error = sum(resid(:).^2);

    MS_cond  = SS_cond / df1;
    MS_error = SS_error / df2;

    F_obs(ti) = MS_cond / MS_error;
end

%% ===== (4) 基于 F 临界值形成时间簇 =====
F_thr = finv(1 - alpha_cluster, df1, df2);   % 单点阈值
fprintf('单点 F 阈值 (p=%.3f): %.3f\n', alpha_cluster, F_thr);

% 找真实簇（只考虑正向簇）
sig_mask = F_obs > F_thr;
[real_clusters, real_cluster_mass] = find_clusters_1d(F_obs, sig_mask);

fprintf('真实数据中簇个数: %d\n', numel(real_cluster_mass));

%% ===== (5) permutation：构造最大簇质量的零分布 =====
max_cluster_mass_perm = zeros(1, n_perm);

fprintf('\n开始 permutation (%d 次)...\n', n_perm);
for perm_i = 1:n_perm
    % ----- 随机打乱每个被试的条件标签 -----
    Y_perm = zeros(size(Y));
    for si = 1:nSubj
        perm_idx = randperm(nCond);  % 随机排列 [1 2 3]
        Y_perm(si,:,:) = Y(si, perm_idx, :);
    end

    % ----- 计算该 perm 下的 F(t) -----
    F_perm = zeros(1, T);
    for ti = 1:T
        Y_sc = squeeze(Y_perm(:,:,ti));

        grand_mean = mean(Y_sc(:));
        cond_mean  = mean(Y_sc, 1);
        subj_mean  = mean(Y_sc, 2);

        SS_cond = nSubj * sum( (cond_mean - grand_mean).^2 );
        resid   = Y_sc - cond_mean - subj_mean + grand_mean;
        SS_error = sum(resid(:).^2);

        MS_cond  = SS_cond / df1;
        MS_error = SS_error / df2;

        F_perm(ti) = MS_cond / MS_error;
    end

    % ----- 在 perm 下找簇，记录最大簇质量 -----
    sig_mask_perm = F_perm > F_thr;
    [~, cluster_mass_perm] = find_clusters_1d(F_perm, sig_mask_perm);

    if isempty(cluster_mass_perm)
        max_cluster_mass_perm(perm_i) = 0;
    else
        max_cluster_mass_perm(perm_i) = max(cluster_mass_perm);
    end

    if mod(perm_i, 100) == 0
        fprintf('  已完成 %d/%d 次 perm\n', perm_i, n_perm);
    end
end

%% ===== (6) 计算每个真实簇的 p 值 =====
crit_mass = quantile(max_cluster_mass_perm, 1 - alpha_sig);
fprintf('\n簇质量阈值 (cluster alpha=%.3f): %.4f\n', alpha_sig, crit_mass);

cluster_pvals = ones(size(real_cluster_mass));
for k = 1:numel(real_cluster_mass)
    cluster_pvals(k) = mean(max_cluster_mass_perm >= real_cluster_mass(k));
end

% 显著簇索引
sig_cluster_idx = find(cluster_pvals < alpha_sig);

fprintf('显著簇数量: %d\n', numel(sig_cluster_idx));
for ii = 1:numel(sig_cluster_idx)
    idx = sig_cluster_idx(ii);
    range = real_clusters{idx};
    fprintf('  簇 %d: 时间 %.3f~%.3f s, 质量=%.3f, p=%.4f\n', ...
        idx, time(range(1)), time(range(end)), real_cluster_mass(idx), cluster_pvals(idx));
end

%% ===== (7) 画图：叠加显著簇高亮 =====
figure('Color','w','Position',[100 100 900 600]); hold on;

% 先画整体 F(t)
plot(time, F_obs, 'k','LineWidth',1.5);
yline(F_thr,'--r','单点阈值','LineWidth',1);

% 用半透明色块标出显著簇
for ii = 1:numel(sig_cluster_idx)
    idx = sig_cluster_idx(ii);
    cluster_range = real_clusters{idx};
    tt = time(cluster_range);
    yy = F_obs(cluster_range);
    patch([tt(1) tt(end) tt(end) tt(1)], ...
          [min(yy) min(yy) max(yy) max(yy)], ...
          [0.8 0.8 1.0], 'FaceAlpha',0.4, 'EdgeColor','none');
end

xlabel('时间 (s)');
ylabel('F 值（三条件效应）');
title('三条件 × time 的 cluster-based permutation (PLV)');
grid on;

%% ===== 保存结果 =====
out_stat.time = time;
out_stat.F_obs = F_obs;
out_stat.F_thr = F_thr;
out_stat.real_clusters = real_clusters;
out_stat.real_cluster_mass = real_cluster_mass;
out_stat.cluster_pvals = cluster_pvals;
out_stat.max_cluster_mass_perm = max_cluster_mass_perm;
out_stat.sig_cluster_idx = sig_cluster_idx;

save(fullfile(path_plv, 'ClusterPerm_PLV_3cond_time.mat'), 'out_stat','-v7.3');

fprintf('\n🎯 cluster-based permutation 完成，结果已保存。\n');


%% ======== 辅助函数：一维 cluster 查找 ========
function [clusters, cluster_mass] = find_clusters_1d(stat_vec, sig_mask)
    % stat_vec: 1×T 的统计量 (F或t)
    % sig_mask: 1×T 的逻辑向量，true 表示超过单点阈值
    stat_vec  = stat_vec(:)';
    sig_mask  = sig_mask(:)';

    clusters = {};
    cluster_mass = [];

    if ~any(sig_mask)
        return;
    end

    % 找连续的1的起止位置
    d = diff([0 sig_mask 0]);
    starts = find(d == 1);
    ends   = find(d == -1) - 1;

    for i = 1:numel(starts)
        idx = starts(i):ends(i);
        clusters{end+1} = idx; %#ok<AGROW>
        cluster_mass(end+1) = sum(stat_vec(idx)); %#ok<AGROW>
    end
end