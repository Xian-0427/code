clear; clc;

%% ================= 路径设置 =================
path_Amy = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_qunti_behavior\';
path_SMG = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_qunti_behavior\';

conds        = {'like','neutral','dislike'};
cond_labels  = {'Like','Neutral','Dislike'};
colors       = {[0.8 0.2 0.2], [0.4 0.4 0.4], [0.2 0.4 0.8]};

fs = 2000;
t  = linspace(-0.5,1.5,4000);
stim_idx = (t >= 0 & t <= 1.2);   % 刺激期

figure('Color','w','Position',[200 200 1050 350]);

%% ============================================================
%% ================== 按条件循环 ===============================
%% ============================================================
for c = 1:numel(conds)

    cond = conds{c};

    files_Amy = dir(fullfile(path_Amy, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));
    files_SMG = dir(fullfile(path_SMG, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));

    HFBA_Amy_all = [];
    HFBA_SMG_all = [];

    fprintf('\n=== 条件: %s ===\n', cond);

    %% ================== 遍历被试 ==================
    for f = 1:length(files_Amy)

        % ---------- 提取被试 ID ----------
        nameA = files_Amy(f).name;
        ptid  = regexp(nameA,'(PT\d+)','match','once');

        idxS = contains({files_SMG.name}, ptid);
        if ~any(idxS)
            fprintf('⚠ %s 缺少 SMG 文件，跳过\n', ptid);
            continue;
        end

        % ---------- 读取数据 ----------
        SA = load(fullfile(files_Amy(f).folder, nameA));
        SS = load(fullfile(files_SMG(idxS).folder, files_SMG(idxS).name));

        HFBA_A = SA.HFBA;
        HFBA_S = SS.HFBA;
        trial_id_A = SA.trial_id;
        trial_id_S = SS.trial_id;

        % ---------- 统一成 T × trial ----------
        if ndims(HFBA_A)==3
            HFBA_A = squeeze(mean(HFBA_A,2));
        end
        if ndims(HFBA_S)==3
            HFBA_S = squeeze(mean(HFBA_S,2));
        end

        % ======================================================
        % ★ 核心：trial_id 精确对齐两个脑区的 trial ★
        % ======================================================
        [common_trial, idxA, idxS] = intersect(trial_id_A, trial_id_S);

        if isempty(common_trial)
            fprintf('⚠ %s 无共同 trial，跳过\n', ptid);
            continue;
        end

        HFBA_A = HFBA_A(:, idxA);
        HFBA_S = HFBA_S(:, idxS);

        % ---------- 刺激期 trial-level 平均 ----------
        mean_A = mean(HFBA_A(stim_idx,:), 1);
        mean_S = mean(HFBA_S(stim_idx,:), 1);

        % ======================================================
        % ★ 被试内 Z-score（trial-level）★
        % ======================================================
        mean_A_z = (mean_A - mean(mean_A)) ./ std(mean_A);
        mean_S_z = (mean_S - mean(mean_S)) ./ std(mean_S);

        HFBA_Amy_all = [HFBA_Amy_all, mean_A_z];
        HFBA_SMG_all = [HFBA_SMG_all, mean_S_z];
    end

    %% ================== 相关分析（Pearson） ==================
    [r, p] = corr(HFBA_Amy_all', HFBA_SMG_all', 'Type','Pearson');

    fprintf('  → trial 数 = %d, r = %.4f, p = %.4g\n', ...
        length(HFBA_Amy_all), r, p);

    %% ================== 绘图 ==================
    subplot(1,3,c);
    scatter(HFBA_Amy_all, HFBA_SMG_all, 14, colors{c}, 'filled'); hold on;

    % 回归线（仅用于可视化）
    poly = polyfit(HFBA_Amy_all, HFBA_SMG_all, 1);
    xx = linspace(min(HFBA_Amy_all), max(HFBA_Amy_all), 200);
    yy = polyval(poly, xx);
    plot(xx,yy,'k','LineWidth',1.5);

    xlabel('Amygdala HFBA (Z, within-subject)');
    ylabel('SMG HFBA (Z, within-subject)');
    title(sprintf('%s\nPearson r = %.3f, p = %.3g', cond_labels{c}, r, p));

    axis square; grid on;
end

sgtitle('Trial-by-trial HFBA correlation (within-subject Z-score)');