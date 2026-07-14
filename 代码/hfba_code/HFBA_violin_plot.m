clear; clc;

%% === 路径设置 ===
path_Amy = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_top8_mid9_bottom8\';
path_SMG = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_top8_mid9_bottom8\';

conds        = {'like','neutral','dislike'};
colors       = {[0.8 0.2 0.2], [0.4 0.4 0.4], [0.2 0.4 0.8]};
cond_labels  = {'Like','Neutral','Dislike'};

fs   = 2000;
t    = linspace(-0.5,1.5,4000);
stim_idx = (t >= 0 & t <= 1.5);   % 刺激期

figure('Color','w','Position',[200 200 1050 350]);

%% ======================= 主循环 ============================
for c = 1:3
    cond = conds{c};
    fprintf('\n====== 条件: %s ======\n', cond);

    files_Amy = dir(fullfile(path_Amy, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));
    files_SMG = dir(fullfile(path_SMG, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));

    HFBA_Amy_all = [];
    HFBA_SMG_all = [];

    for f = 1:length(files_Amy)

        nameA = files_Amy(f).name;
        ptid  = regexp(nameA, '(PT\d+)', 'match', 'once');

        % 找对应 SMG 文件
        idxS = contains({files_SMG.name}, ptid);
        if ~any(idxS)
            fprintf('⚠️ %s 缺少 SMG → 跳过\n', ptid);
            continue;
        end

        %% === 读取数据 ===
        SA = load(fullfile(path_Amy, nameA));
        SS = load(fullfile(files_SMG(idxS).folder, files_SMG(idxS).name));

        HFBA_A = SA.HFBA;
        HFBA_S = SS.HFBA;
        idA    = SA.trial_id;
        idS    = SS.trial_id;

        %% === 确保 trial 对齐 ===
        [common_id, idxA, idxS2] = intersect(idA, idS);

        if isempty(common_id)
            fprintf('⚠️ %s trial 无交集 → 跳过\n', ptid);
            continue;
        end

        HFBA_A = HFBA_A(:, idxA);
        HFBA_S = HFBA_S(:, idxS2);

        %% === 每个 trial 取 HFBA(0~1.5s) 平均 ===
        mean_A = mean(HFBA_A(stim_idx,:),1);
        mean_S = mean(HFBA_S(stim_idx,:),1);

        HFBA_Amy_all = [HFBA_Amy_all, mean_A];
        HFBA_SMG_all = [HFBA_SMG_all, mean_S];
        
        fprintf('  %s: 合并 trial %d 个\n', ptid, length(mean_A));
    end

    %% === 强制对齐长度（一般不会用到，因为 trial_id 已对齐）===
    nAll = min(length(HFBA_Amy_all), length(HFBA_SMG_all));
    HFBA_Amy_all = HFBA_Amy_all(1:nAll);
    HFBA_SMG_all = HFBA_SMG_all(1:nAll);

    %% === trial-by-trial Pearson 相关 ===
    [r, p] = corr(HFBA_Amy_all', HFBA_SMG_all');
    fprintf('→ 条件 %s 总计 trial=%d | r=%.4f, p=%.4g\n', ...
        cond, nAll, r, p);

    %% === 绘图 ===
    subplot(1,3,c);
    scatter(HFBA_Amy_all, HFBA_SMG_all, 12, colors{c}, 'filled'); hold on;

    % 回归线
    poly = polyfit(HFBA_Amy_all, HFBA_SMG_all, 1);
    xx   = linspace(min(HFBA_Amy_all), max(HFBA_Amy_all), 200);
    yy   = polyval(poly, xx);
    plot(xx, yy, 'k-', 'LineWidth', 1.5);

    xlabel('Amygdala HFBA mean(0-1.5s)');
    ylabel('SMG HFBA mean(0-1.5s)');
    title(sprintf('%s\nr=%.4f, p=%.4g', cond_labels{c}, r, p));
    grid on;
end

sgtitle('Trial-by-trial HFBA Correlation: Amygdala vs SMG');