%% === Step 5: 传统假设检验 (Bar Plot + Paired T-test) ===
clear; clc; close all;

%% 1. 参数设置
fs = 2000;
time_window = [0, 1.4]; 

% 【手动设置纵坐标范围】在此修改：[下限, 上限]
% 例如：[-50, 150]
manual_ylim = [-10,10 ]; 

% 路径与被试
path_amyg = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_top4_mid9_bottom4\';
path_smg  = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_top4_mid9_bottom4\';
subjects = {'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037',...
            'PT043','PT044','PT046','PT051','PT052','PT053','PT059'};
conditions = {'like', 'dislike', 'neutral'};

%% 2. 主绘图循环
figure('Color','w','Position',[100 100 1200 500]); 

for ci = 1:length(conditions)
    cond = conditions{ci};
    subplot(1, 3, ci); hold on; 
    
    % --- 加载数据 ---
    raw_amyg = load_roi_data(path_amyg, subjects, fs, cond);
    raw_smg  = load_roi_data(path_smg,  subjects, fs, cond);
    
    % 剔除无效
    valid = ~any(isnan(raw_amyg), 2) & ~any(isnan(raw_smg), 2);
    t_all = linspace(-0.5, 1.5, 4000);
    idx_win = (t_all >= time_window(1)) & (t_all <= time_window(2));
    
    val_amyg = mean(raw_amyg(valid, idx_win), 2);
    val_smg  = mean(raw_smg(valid,  idx_win), 2);
    N = sum(valid);
    
    % --- 统计分析 ---
    [h, p, ~, stats] = ttest(val_amyg, val_smg);
    
    % --- 绘图 ---
    data_plot = [val_amyg, val_smg]; 
    mean_plot = mean(data_plot);
    sem_plot  = std(data_plot) ./ sqrt(N);
    
    % 柱状图
    b = bar([1, 2], mean_plot, 'FaceColor', 'flat');
    b.CData(1,:) = [0.8 0.2 0.2]; % Amyg 红
    b.CData(2,:) = [0.2 0.4 0.8]; % SMG 蓝
    b.FaceAlpha  = 0.5;
    
    % 误差棒与个体连线
    errorbar([1, 2], mean_plot, sem_plot, 'k.', 'LineWidth', 1.5);
    plot([1, 2], data_plot', 'o-', 'Color', [0.6 0.6 0.6, 0.4], ...
        'MarkerFaceColor', [0.9 0.9 0.9], 'MarkerSize', 4);
    
    % --- 统一坐标轴与显著性标注 ---
    ylim(manual_ylim);
    
    % 计算显著性横线高度：设在整个 y 轴量程的 85% 位置
    y_range = manual_ylim(2) - manual_ylim(1);
    line_h = manual_ylim(1) + 0.85 * y_range; 
    
    line([1, 2], [line_h, line_h], 'Color', 'k', 'LineWidth', 1);
    
    sig_txt = 'n.s.';
    if p < 0.001, sig_txt = '***';
    elseif p < 0.01, sig_txt = '**';
    elseif p < 0.05, sig_txt = '*';
    end
    
    text(1.5, line_h, sig_txt, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'bottom', 'FontSize', 14, 'FontWeight', 'bold');
    
    % 装饰
    set(gca, 'XTick', [1 2], 'XTickLabel', {'Amyg', 'SMG'}, 'FontSize', 18);
    ylabel('Mean HFBA Change (%)');
    title(sprintf('Condition: %s\nt=%.2f, p=%.3f', cond, stats.tstat, p));
    grid on;
end

%% === 辅助函数：加载数据 ===
function data_mat = load_roi_data(roi_path, sub_list, fs, cond)
    data_mat = [];
    for i = 1:length(sub_list)
        fname = sprintf('%s_%d_%s_HFBA.mat', sub_list{i}, fs, cond);
        fpath = fullfile(roi_path, fname);
        if isfile(fpath)
            S = load(fpath);
            if isfield(S, 'HFBA')
                tmp = S.HFBA;
                if size(tmp,1) < size(tmp,2), tmp = tmp'; end
                if ~isempty(tmp)
                    data_mat = [data_mat; mean(tmp, 2, 'omitnan')' * 100];
                else
                    data_mat = [data_mat; nan(1, 4000)];
                end
            else
                 data_mat = [data_mat; nan(1, 4000)];
            end
        else
            data_mat = [data_mat; nan(1, 4000)];
        end
    end
end