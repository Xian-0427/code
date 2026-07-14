
%% ===============================================================
% Step 9 — PLV Pairwise Bar Plots (0~1.5s)
% 目的：分开绘制三组两两比较的柱状图
% 布局：1行3列
% 颜色：Like=红, Neutral=灰, Dislike=蓝
% ===============================================================
clear; clc; close all;

%% 1. 参数设置
% 路径 (Step 3 的输出路径)
root_dir = 'D:\颜色审美\PLV\test3\1~20Hz\PLV_results_bestChan\';
group_file = fullfile(root_dir, 'Group_PLV_bestChan.mat');

% 【关键】时间窗口 (刺激后 0 ~ 1.5s)
time_win = [0, 1.5]; 

% 定义颜色映射 (根据你的要求修改)
color_map = containers.Map;
color_map('Like')    = [0.8 0.2 0.2]; % 红色
color_map('Neutral') = [0.6 0.6 0.6]; % 灰色
color_map('Dislike') = [0.2 0.4 0.8]; % 蓝色

%% 2. 加载数据 & 计算均值
if ~isfile(group_file)
    error('找不到文件: %s', group_file);
end
G = load(group_file);
GroupPLV = G.GroupPLV;
time = G.time;

% 找到时间窗索引
t_idx = time >= time_win(1) & time <= time_win(2);
fprintf('分析时间窗: %.2fs ~ %.2fs\n', time_win(1), time_win(2));

% 准备数据矩阵 [N x 3]
% 1:Like, 2:Neutral, 3:Dislike
data_mat = zeros(size(GroupPLV.like, 1), 3);
data_mat(:, 1) = mean(GroupPLV.like(:, t_idx), 2);
data_mat(:, 2) = mean(GroupPLV.neutral(:, t_idx), 2);
data_mat(:, 3) = mean(GroupPLV.dislike(:, t_idx), 2);

nSub = size(data_mat, 1);

%% 3. 定义要比较的配对
% 格式：{索引1, 索引2, '名字1', '名字2'}
pairs = {
    1, 2, 'Like',    'Neutral';
    1, 3, 'Like',    'Dislike';
    2, 3, 'Neutral', 'Dislike';
};

%% 4. 循环绘图 (3个子图)
figure('Color','w','Position',[100 200 1200 500]); 

for k = 1:size(pairs, 1)
    % --- 准备当前配对的数据 ---
    idx1 = pairs{k, 1};
    idx2 = pairs{k, 2};
    name1 = pairs{k, 3};
    name2 = pairs{k, 4};
    
    current_data = data_mat(:, [idx1, idx2]); % [N x 2]
    
    % --- 统计分析 (配对 T 检验) ---
    [~, p, ~, stats] = ttest(current_data(:,1), current_data(:,2));
    
    % --- 开始绘图 ---
    subplot(1, 3, k); hold on;
    
    % 计算均值和SEM
    means = mean(current_data, 1);
    sems  = std(current_data, 0, 1) ./ sqrt(nSub);
    
    % 4.1 画两个柱子 (Bar)
    % 柱子 1
    b1 = bar(1, means(1), 'FaceColor', 'flat');
    b1.CData = color_map(name1);
    b1.FaceAlpha = 0.6; b1.EdgeColor = 'none'; b1.BarWidth = 0.6;
    
    % 柱子 2
    b2 = bar(2, means(2), 'FaceColor', 'flat');
    b2.CData = color_map(name2);
    b2.FaceAlpha = 0.6; b2.EdgeColor = 'none'; b2.BarWidth = 0.6;
    
    % 4.2 画个体连线 (Spaghetti)
    plot([1, 2], current_data', 'Color', [0.7 0.7 0.7, 0.5], ...
        'LineWidth', 1, 'Marker', 'o', 'MarkerSize', 5, ...
        'MarkerFaceColor', 'w', 'MarkerEdgeColor', [0.5 0.5 0.5]);
    
    % 4.3 画误差棒 (Error Bar)
    errorbar([1, 2], means, sems, 'k.', 'LineWidth', 2, 'CapSize', 12);
    
    % 4.4 标记显著性
    % 自动确定横线高度
    y_max = max(current_data(:));
    y_range = range(current_data(:));
    if y_range == 0, y_range = 1; end
    sig_h = y_max + y_range * 0.1;
    
    % 画横线
    plot([1, 2], [sig_h, sig_h], 'k-', 'LineWidth', 1.5);
    % 画两端竖线
    tick_len = y_range * 0.03;
    plot([1, 1], [sig_h-tick_len, sig_h], 'k-', 'LineWidth', 1.5);
    plot([2, 2], [sig_h-tick_len, sig_h], 'k-', 'LineWidth', 1.5);
    
    % 标星号
    if p < 0.001, txt = '***';
    elseif p < 0.01, txt = '**';
    elseif p < 0.05, txt = '*';
    else, txt = 'n.s.';
    end
    text(1.5, sig_h, txt, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'bottom', 'FontSize', 20, 'FontWeight', 'bold');
    
    % 4.5 装饰
    set(gca, 'XTick', [1, 2], 'XTickLabel', {name1, name2}, 'FontSize', 20, 'FontWeight', 'bold');
    ylabel(sprintf('Mean PLV (0-1.5s)'));
    title(sprintf('%s vs %s\n(t=%.2f, p=%.3f)', name1, name2, stats.tstat, p));
    
    % 调整 Y 轴范围，留出顶部空间给星号
    ylim([min(current_data(:))*0.8, sig_h + y_range*0.15]);
    xlim([0.4, 2.6]);
    grid on; box off;
end

% 保存
saveas(gcf, fullfile(root_dir, 'Step9_PLV_3Pairs_BarPlots.png'));
fprintf('绘图完成！已保存到 %s\n', fullfile(root_dir, 'Step9_PLV_3Pairs_BarPlots.png'));