clear; clc;

%% ================= 参数：选一个被试 =================
subj = 'PT005';   % <<< 改这里：PT009 / PT011 ...

%% ================= 路径设置 =================
path_Amy = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_qunti_behavior\';
path_SMG = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_qunti_behavior\';

conds       = {'like','neutral','dislike'};
cond_labels = {'Like','Neutral','Dislike'};
colors      = {[0.8 0.2 0.2], [0.4 0.4 0.4], [0.2 0.4 0.8]};

fs = 2000;
t  = linspace(-0.5,1.5,4000);
stim_idx = (t >= 0 & t <= 1.5);

%% ============== 开关：是否做被试内Z分数 ==============
do_zscore = true;

figure('Color','w','Position',[250 200 1050 350]);

for c = 1:numel(conds)
    cond = conds{c};

    %% ---------- 定位文件（精确到该被试） ----------
    fA = dir(fullfile(path_Amy, sprintf('%s_%d_%s_HFBA.mat', subj, fs, cond)));
    fS = dir(fullfile(path_SMG, sprintf('%s_%d_%s_HFBA.mat', subj, fs, cond)));

    subplot(1,3,c); hold on; grid on; axis square;

    if isempty(fA) || isempty(fS)
        title(sprintf('%s\n(缺文件)', cond_labels{c}));
        fprintf('⚠ %s %s 缺文件，跳过\n', subj, cond);
        continue;
    end

    %% ---------- 读取数据 ----------
    SA = load(fullfile(fA(1).folder, fA(1).name));
    SS = load(fullfile(fS(1).folder, fS(1).name));

    HFBA_A = SA.HFBA;
    HFBA_S = SS.HFBA;
    trial_id_A = SA.trial_id;
    trial_id_S = SS.trial_id;

    %% ---------- 统一成 T × trial ----------
    if ndims(HFBA_A)==3
        HFBA_A = squeeze(mean(HFBA_A,2));   % 对通道平均
    end
    if ndims(HFBA_S)==3
        HFBA_S = squeeze(mean(HFBA_S,2));
    end

    %% ---------- trial_id 对齐 ----------
    [common_trial, idxA, idxS] = intersect(trial_id_A, trial_id_S);

    if isempty(common_trial)
        title(sprintf('%s\n(无共同trial)', cond_labels{c}));
        fprintf('⚠ %s %s 无共同 trial，跳过\n', subj, cond);
        continue;
    end

    HFBA_A = HFBA_A(:, idxA);
    HFBA_S = HFBA_S(:, idxS);

    %% ---------- 刺激期 trial-level 平均 ----------
    mean_A = mean(HFBA_A(stim_idx,:), 1);
    mean_S = mean(HFBA_S(stim_idx,:), 1);

    %% ---------- 被试内Z-score（可选） ----------
    if do_zscore
        mean_A = (mean_A - mean(mean_A)) ./ std(mean_A);
        mean_S = (mean_S - mean(mean_S)) ./ std(mean_S);
        xlabel_str = 'Amygdala HFBA (Z, within-subject)';
        ylabel_str = 'SMG HFBA (Z, within-subject)';
    else
        xlabel_str = 'Amygdala mean HFBA';
        ylabel_str = 'SMG mean HFBA';
    end

    %% ---------- Pearson 相关 ----------
    [r, p] = corr(mean_A', mean_S', 'Type','Pearson');

    fprintf('✅ %s | %s | trials=%d | r=%.4f | p=%.4g\n', ...
        subj, cond, numel(mean_A), r, p);

    %% ---------- 绘图：散点 + 回归线 ----------
    scatter(mean_A, mean_S, 18, colors{c}, 'filled');

    poly = polyfit(mean_A, mean_S, 1);
    xx = linspace(min(mean_A), max(mean_A), 200);
    yy = polyval(poly, xx);
    plot(xx, yy, 'k', 'LineWidth', 1.5);

    xlabel(xlabel_str);
    ylabel(ylabel_str);
    title(sprintf('%s\nr = %.3f, p = %.3g', cond_labels{c}, r, p));
end

sgtitle(sprintf('Single-subject trial-by-trial HFBA correlation: %s (trial_id aligned)', subj));