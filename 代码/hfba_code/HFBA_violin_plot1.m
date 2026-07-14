%% ========== Trial-by-trial HFBA correlation (Amygdala vs SMG, trial_id 确保对齐) ==========
clear; clc;

%% === 1. 参数与路径设置 ===
path_Amy = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_qunti_behavior_top3_bottom3\';
path_SMG = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_qunti_behavior_top3_bottom3\';

% ★★★ 在这里定义你要筛选的被试编号 ★★★
target_subjects = {'PT005','PT009','PT014','PT019','PT037',...
                   'PT046','PT052','PT053','PT059'};

conds        = {'like','neutral','dislike'};
colors       = {[0.8 0.2 0.2], [0.4 0.4 0.4], [0.2 0.4 0.8]};
cond_labels  = {'Like','Neutral','Dislike'};
fs   = 2000;
t    = linspace(-0.5,1.5,4000);
stim_idx = (t >= 0 & t <= 1.5);

figure('Color','w','Position',[200 200 1050 350]);
    
for c = 1:3
    cond = conds{c};
    files_Amy = dir(fullfile(path_Amy, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));
    files_SMG = dir(fullfile(path_SMG, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));
    
    HFBA_Amy_all = [];
    HFBA_SMG_all = [];
    
    fprintf('\n=== 条件: %s ===\n', cond);
    
    %% ---- 遍历文件夹中找到的所有文件 ----
    for f = 1:length(files_Amy)
        % 1. 获取当前文件的被试 ID
        nameA = files_Amy(f).name;
        ptid  = regexp(nameA, '(PT\d+)', 'match', 'once');
        
        % ★★★ 核心筛选逻辑：如果不在目标列表中，则跳过 ★★★
        if ~ismember(ptid, target_subjects)
            % fprintf('  - %s 不在目标列表中，跳过。\n', ptid); % 可选：取消注释以查看跳过了谁
            continue; 
        end
        
        % 2. 检查是否有对应的 SMG 文件
        idxS = contains({files_SMG.name}, ptid);
        if ~any(idxS)
            fprintf('⚠️ 被试 %s (在列表中) 缺少 SMG 文件，跳过\n', ptid);
            continue;
        end
        
        % 3. 读取数据
        fprintf('  正在处理: %s ...\n', ptid);
        SA = load(fullfile(files_Amy(f).folder, nameA));
        SS = load(fullfile(files_SMG(idxS).folder, files_SMG(idxS).name));
        
        HFBA_A = SA.HFBA;          
        trial_id_A = SA.trial_id;  
        HFBA_S = SS.HFBA;
        trial_id_S = SS.trial_id;
        
        % 4. 维度处理 (统一成 T × trial)
        if ndims(HFBA_A)==3
            HFBA_A = squeeze(mean(HFBA_A,2));
        end
        if ndims(HFBA_S)==3
            HFBA_S = squeeze(mean(HFBA_S,2));
        end
        
        % 5. 按 trial_id 精确对齐
        [common_trial, idxA, idxS] = intersect(trial_id_A, trial_id_S);
        if isempty(common_trial)
            fprintf('⚠️ 被试 %s 无共同 trial，跳过\n', ptid);
            continue;
        end
        
        HFBA_A = HFBA_A(:, idxA); 
        HFBA_S = HFBA_S(:, idxS);
        
        % 6. 取刺激期均值
        mean_A = mean(HFBA_A(stim_idx,:), 1);
        mean_S = mean(HFBA_S(stim_idx,:), 1);
        
        HFBA_Amy_all = [HFBA_Amy_all, mean_A];
        HFBA_SMG_all = [HFBA_SMG_all, mean_S];
    end
    
    %% ---- 汇总并计算相关性 ----
    if isempty(HFBA_Amy_all)
        fprintf('  没有提取到任何有效数据！\n');
        continue;
    end
    
    [r, p] = corr(HFBA_Amy_all', HFBA_SMG_all');
    fprintf('  → 汇总试次: %d, r = %.4f, p = %.4g\n', length(HFBA_Amy_all), r, p);
    
    %% ---- 绘图 ----
    subplot(1,3,c);
    scatter(HFBA_Amy_all, HFBA_SMG_all, 15, colors{c}, 'filled', 'MarkerFaceAlpha', 0.6); hold on;
    
    % 拟合线
    poly = polyfit(HFBA_Amy_all, HFBA_SMG_all, 1);
    x_range = [min(HFBA_Amy_all), max(HFBA_Amy_all)];
    y_fit   = polyval(poly, x_range);
    plot(x_range, y_fit, 'Color', 'k', 'LineWidth', 1.5, 'LineStyle', '-');
    
    xlabel('Amygdala HFBA');
    ylabel('SMG HFBA');
    title(sprintf('%s\nr = %.3f, p = %.3f', cond_labels{c}, r, p));
    grid on;
    axis square;
end

sgtitle('Trial-by-trial Correlation (Selected Subjects)');