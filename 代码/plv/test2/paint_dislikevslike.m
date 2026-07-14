%% =====================================================================
% Step5 — Like vs Dislike 的 1D cluster-based permutation (PLV 时间序列)
%   输入: Step2 (Morlet wavelet) 输出的:
%         <sub>_like_PLV_wavelet.mat
%         <sub>_dislike_PLV_wavelet.mat
%
%   输出:
%     1) Group-level like / dislike 平均 PLV(t) 曲线
%     2) 显著时间簇 (cluster mass + p 值)
%     3) 一张 Fig.4B 风格的图 + .mat 结果文件
% =====================================================================

clear; clc;

%% ===== 路径 & 参数 =====
root_in  = 'D:\颜色审美\PLV\bestChannel_sliding_wavelet\';
save_dir = 'D:\颜色审美\PLV\Group_cluster\';
if ~exist(save_dir, 'dir'); mkdir(save_dir); end

subjects = {'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037','PT043',...
            'PT044','PT046','PT051','PT052','PT053','PT054','PT059'};

alpha_cluster = 0.05;   % 形成簇的阈值 (未校正 p, 双侧)
n_perm        = 2000;   % 置换次数

%% =====================================================================
%             Step1 — 读取所有被试 like / dislike PLV_t
% =====================================================================

PLV_like = [];
PLV_dis  = [];
time_vec = [];

for si = 1:numel(subjects)
    sub = subjects{si};
    
    f_like = fullfile(root_in, sprintf('%s_like_PLV_wavelet.mat', sub));
    f_dis  = fullfile(root_in, sprintf('%s_dislike_PLV_wavelet.mat', sub));
    
    if ~exist(f_like,'file') || ~exist(f_dis,'file')
        fprintf('⚠ %s 缺 like 或 dislike 文件，跳过\n', sub);
        continue;
    end
    
    S1 = load(f_like);
    S2 = load(f_dis);
    
    if isempty(time_vec)
        time_vec = S1.out.time;
    end
    
    PLV_like = [PLV_like; S1.out.PLV_t];  % [sub × time]
    PLV_dis  = [PLV_dis;  S2.out.PLV_t];
end

nSubj = size(PLV_like,1);
nTime = numel(time_vec);

fprintf('\n有效被试数: %d, 时间点数: %d\n', nSubj, nTime);

%% =====================================================================
%           Step2 — 计算观测 t 值 & 形成观测簇
% =====================================================================

% 差值 (like - dislike)，配对设计
D = PLV_like - PLV_dis;  % [sub × time]

% 观测 t 值 (手写 t，避免依赖统计工具箱)
meanD = mean(D,1);
stdD  = std(D,0,1);
t_obs = meanD ./ (stdD / sqrt(nSubj));   % [1 × time]

% 形成簇的 t 阈值（双侧）
t_thr = tinv(1 - alpha_cluster/2, nSubj-1);
fprintf('簇形成阈值 t = %.3f (df = %d, alpha = %.3f, 双侧)\n', ...
        t_thr, nSubj-1, alpha_cluster);

sig_mask = abs(t_obs) > t_thr;   % 显著点（二值化）

% --- 找连通簇 ---
clusters = struct('ind',{}, 'mass',{}, 'sign',{});
if any(sig_mask)
    diffMask = diff([0 sig_mask 0]);
    c_start = find(diffMask == 1);
    c_end   = find(diffMask == -1) - 1;
    
    for k = 1:numel(c_start)
        idx = c_start(k):c_end(k);
        clusters(k).ind  = idx;
        clusters(k).mass = sum(abs(t_obs(idx)));    % cluster mass = |t| 累和
        clusters(k).sign = sign(mean(t_obs(idx)));  % 正簇 or 负簇
    end
end

fprintf('观测到 %d 个簇。\n', numel(clusters));

%% =====================================================================
%           Step3 — 置换检验：构造 null cluster mass 分布
% =====================================================================

max_mass_perm = zeros(n_perm,1);

fprintf('\n开始 %d 次 permutation...\n', n_perm);
for p = 1:n_perm
    
    % 对每个被试随机翻转差值符号 (like ↔ dislike 对调)
    flip_sign = (rand(nSubj,1) > 0.5)*2 - 1;  % ±1
    D_perm = D .* flip_sign;                  % [sub × time]
    
    meanD_perm = mean(D_perm,1);
    stdD_perm  = std(D_perm,0,1);
    t_perm     = meanD_perm ./ (stdD_perm / sqrt(nSubj));
    
    sig_mask_perm = abs(t_perm) > t_thr;
    
    % 找 permutation 中的最大 cluster mass
    mass_p = 0;
    if any(sig_mask_perm)
        diffMask_p = diff([0 sig_mask_perm 0]);
        p_start = find(diffMask_p == 1);
        p_end   = find(diffMask_p == -1)-1;
        
        for k = 1:numel(p_start)
            idx = p_start(k):p_end(k);
            mass_k = sum(abs(t_perm(idx)));
            if mass_k > mass_p
                mass_p = mass_k;
            end
        end
    end
    max_mass_perm(p) = mass_p;
    
    if mod(p,100)==0
        fprintf('  permutation %d / %d 完成\n', p, n_perm);
    end
end

%% =====================================================================
%           Step4 — 计算每个观测簇的 p 值
% =====================================================================

for k = 1:numel(clusters)
    mass_obs = clusters(k).mass;
    pval = mean(max_mass_perm >= mass_obs);
    clusters(k).pval = pval;
    
    fprintf('簇 %d: 时间 %.3f ~ %.3f s, mass=%.2f, p=%.4f, sign=%+d\n', ...
        k, time_vec(clusters(k).ind(1)), time_vec(clusters(k).ind(end)), ...
        mass_obs, pval, clusters(k).sign);
end

%% =====================================================================
%           Step5 — 绘图: Fig.4B 风格
% =====================================================================

mean_like = mean(PLV_like,1);
mean_dis  = mean(PLV_dis,1);

sem_like  = std(PLV_like,0,1) ./ sqrt(nSubj);
sem_dis   = std(PLV_dis,0,1) ./ sqrt(nSubj);

figure('Color','w','Position',[200 200 950 500]); hold on;

% --- 1) like / dislike 平均 + SEM 阴影 ---
col_like = [0.2 0.4 0.8];
col_dis  = [0.8 0.2 0.2];

% like
fill([time_vec fliplr(time_vec)], ...
     [mean_like-sem_like fliplr(mean_like+sem_like)], ...
     col_like, 'FaceAlpha',0.20,'EdgeColor','none');
plot(time_vec, mean_like, 'Color', col_like, 'LineWidth', 2.5);

% dislike
fill([time_vec fliplr(time_vec)], ...
     [mean_dis-sem_dis fliplr(mean_dis+sem_dis)], ...
     col_dis, 'FaceAlpha',0.20,'EdgeColor','none');
plot(time_vec, mean_dis, 'Color', col_dis, 'LineWidth', 2.5);

xline(0,'--k','LineWidth',1.5);

xlabel('时间 (s)','FontSize',14);
ylabel('PLV (1–20 Hz)','FontSize',14);
title(sprintf('Like vs Dislike PLV — cluster-based permutation (N = %d)', nSubj), ...
      'FontSize',16,'FontWeight','bold');
legend({'喜欢 ± SEM','喜欢均值','不喜欢 ± SEM','不喜欢均值'}, ...
       'FontSize',12,'Location','northwest');

xlim([time_vec(1) time_vec(end)]);
ylim([0 1]);
grid on;

% --- 2) 在图底部标出显著 cluster ---
y_min = ylim;  % 当前 y 轴范围
y_bar = y_min(1) - 0.03*(y_min(2)-y_min(1));  % 在稍微下面一点画横线

hold on;
for k = 1:numel(clusters)
    if clusters(k).pval < 0.05
        idx = clusters(k).ind;
        patch([time_vec(idx(1)) time_vec(idx(end)) ...
               time_vec(idx(end)) time_vec(idx(1))], ...
              [y_bar y_bar y_bar+0.01 y_bar+0.01], ...
              [0 0 0], 'EdgeColor','none','FaceAlpha',0.6);
    end
end

% 调整 y 轴让下方显著条可见
ylim([y_min(1)-0.05*(y_min(2)-y_min(1)) , y_min(2)]);

saveas(gcf, fullfile(save_dir, 'Group_PLV_like_vs_dislike_cluster.png'));

%% =====================================================================
%           Step6 — 保存结果
% =====================================================================

result = struct();
result.subjects = subjects;
result.time     = time_vec;
result.PLV_like = PLV_like;
result.PLV_dis  = PLV_dis;
result.t_obs    = t_obs;
result.clusters = clusters;
result.max_mass_perm = max_mass_perm;
result.alpha_cluster = alpha_cluster;
result.n_perm = n_perm;

save(fullfile(save_dir, 'Group_PLV_cluster_like_vs_dislike.mat'), 'result','-v7.3');

fprintf('\n🎯 cluster-based permutation 完成！\n结果已保存到:\n  %s\n', save_dir);