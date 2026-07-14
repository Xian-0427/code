%% ===============================================================
% Step4 — PLV cluster-based permutation (三条件两两比较)
% 最终完善版：定制颜色 + 隐藏基线显著 + 完美复刻图例 (Stimulus on, p<0.05)
% ===============================================================
clear; clc; close all;
ft_defaults;   % FieldTrip 初始化

%% ===== 1. 路径设置 =====
root = 'D:\颜色审美\PLV\test3\1~20Hz\PLV_results_bestChan\';
groupFile = fullfile(root, 'Group_PLV_bestChan.mat');

%% ===== 2. 加载数据 =====
if ~isfile(groupFile)
    error('找不到文件: %s', groupFile);
end
G = load(groupFile);
GroupPLV = G.GroupPLV;
time = G.time;                 
subjects = G.subjects;
nSub = numel(subjects);
nTime = numel(time);
fprintf('Loaded %d subjects. Time points = %d\n', nSub, nTime);

%% ===== 3. 颜色定义 =====
% Dislike=红, Like=蓝, Neutral=灰
colorMap = containers.Map;
colorMap('like')    = [0.8 0.2 0.2];  % 红色
colorMap('dislike') = [0.2 0.4 0.8];  % 蓝色
colorMap('neutral') = [0.6 0.6 0.6];  % 灰色

%% ===== 4. 包装为 FieldTrip 格式 =====
make_ft = @(x) struct( ...
    'avg', x, ...
    'dimord','chan_time', ...
    'time', time, ...
    'label', {{'PLV'}} ...
    );
data.like    = arrayfun(@(i) make_ft(GroupPLV.like(i,:)),    1:nSub, 'UniformOutput', false);
data.neutral = arrayfun(@(i) make_ft(GroupPLV.neutral(i,:)), 1:nSub, 'UniformOutput', false);
data.dislike = arrayfun(@(i) make_ft(GroupPLV.dislike(i,:)), 1:nSub, 'UniformOutput', false);

%% ===== 5. Cluster 统计配置 =====
cfg = [];
cfg.method           = 'montecarlo';
cfg.statistic        = 'depsamplesT';
cfg.correctm         = 'cluster';
cfg.clusteralpha     = 0.05;
cfg.clusterstatistic = 'maxsum';
cfg.minnbchan        = 0;
cfg.neighbours       = [];
cfg.tail             = 0;
cfg.clustertail      = 0;
cfg.alpha            = 0.05;
cfg.numrandomization = 'all';

% 设计矩阵
design = zeros(2, 2*nSub);
design(1,:) = [1:nSub  1:nSub];
design(2,:) = [ones(1,nSub) 2*ones(1,nSub)];
cfg.design = design;
cfg.uvar = 1;
cfg.ivar = 2;

%% ===== 6. 循环计算与绘图 (纯净版) =====
% --- 平滑参数设置 ---
smooth_span = 100; 

pairs = {
    'like', 'neutral';
    'like', 'dislike';
    'neutral', 'dislike';
};

for pi = 1:size(pairs,1)
    A = pairs{pi,1};
    B = pairs{pi,2};
    fprintf('\n===== Processing: %s vs %s =====\n', A, B);
    
    % --- 运行统计 ---
    stat = ft_timelockstatistics(cfg, data.(A){:}, data.(B){:});
    
    % --- 开始绘图 ---
    fig = figure('Position',[200 200 800 400], 'Color', 'w'); % 稍微调窄一点更美观
    hold on;
    
    % 6.1 获取颜色
    cA = colorMap(A);
    cB = colorMap(B);
    
    % 6.2 计算并平滑均值曲线
    s_meanA = smoothdata(mean(GroupPLV.(A), 1), 'movmean', smooth_span);
    s_meanB = smoothdata(mean(GroupPLV.(B), 1), 'movmean', smooth_span);
    
    % 6.3 绘制曲线
    plot(time, s_meanA, 'Color', cA, 'LineWidth', 2.5); % 稍微加粗一点点
    plot(time, s_meanB, 'Color', cB, 'LineWidth', 2.5);
    
    % 6.4 绘制 0 时刻竖线 (仅保留这条基准线)
    xline(0, '--k', 'LineWidth', 1.2); 
     ylim([0, 0.5]);
    % 6.5 绘制显著性标记
    sigMask = (stat.mask == 1);
    sigMask(time < 0) = 0; 
    
    if any(sigMask)
        sig_indices = find(sigMask);
        yL = ylim;
        % 将显著点放在底部
        sig_y = yL(1) + 0.05 * (yL(2)-yL(1)); 
        plot(time(sig_indices), repmat(sig_y, size(sig_indices)), ...
             '.', 'Color', 'k', 'MarkerSize', 8);
    end
    
    % 6.6 装饰与坐标轴修饰
    xlabel('Time (s)','FontSize', 20); 
    ylabel('PLV','FontSize', 20);
    
    grid off;             % 去掉网格
    box off;              % 去掉右侧和上方边框
    set(gca, 'TickDir', 'out', 'FontSize', 18); % 刻度线朝外，设置字体大小
    
    xlim([-0.5, 1.5]);    % 设置时间范围
    ylim([0, 0.5]);
    title(sprintf('%s vs %s', A, B), 'Interpreter', 'none', 'FontSize', 20);
    % 保存 (文件名区分 A vs B 即可)
    saveas(fig, fullfile(root, sprintf('PLV_%s_vs_%s_Clean.png', A, B)));
end