%% ========== Trial-by-trial HFBA correlation (PEAK, Amygdala vs SMG, trial_id 对齐) ==========
clear; clc;

%% === 路径设置 ===
path_Amy = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_top6_mid9_bottom6\';
path_SMG = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_top6_mid9_bottom6\';

conds        = {'like','neutral','dislike'};
colors       = {[0.8 0.2 0.2], [0.4 0.4 0.4], [0.2 0.4 0.8]};
cond_labels  = {'Like','Neutral','Dislike'};

fs   = 2000;
t    = linspace(-0.5,1.5,4000);

% ===== 刺激期索引 =====
stim_idx = (t >= 0 & t <= 1.5);

% ===== 可选：只在刺激期内更窄的窗口找 peak（例如 0~1.2s）=====
% stim_idx = (t >= 0 & t <= 1.2);

figure('Color','w','Position',[200 200 1050 350]);

for c = 1:3
    cond = conds{c};

    files_Amy = dir(fullfile(path_Amy, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));
    files_SMG = dir(fullfile(path_SMG, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));

    HFBA_Amy_all = [];
    HFBA_SMG_all = [];

    fprintf('\n=== 条件: %s ===\n', cond);

    %% ---- 遍历所有被试 ----
    for f = 1:length(files_Amy)

        % ----- 找到同名被试 -----
        nameA = files_Amy(f).name;
        ptid  = regexp(nameA, '(PT\d+)', 'match', 'once');

        idxS = contains({files_SMG.name}, ptid);
        if ~any(idxS)
            fprintf('⚠ 被试 %s 缺少 SMG 文件，跳过\n', ptid);
            continue;
        end

        % 读取两个脑区 HFBA
        SA = load(fullfile(files_Amy(f).folder, nameA));
        SS = load(fullfile(files_SMG(idxS).folder, files_SMG(idxS).name));

        HFBA_A = SA.HFBA;          % T×trial 或 T×chan×trial
        trial_id_A = SA.trial_id;  % 1×trial

        HFBA_S = SS.HFBA;
        trial_id_S = SS.trial_id;

        % ---- 统一成 T × trial（如有通道维则先对通道平均）----
        if ndims(HFBA_A)==3
            HFBA_A = squeeze(mean(HFBA_A,2));  % T×trial
        end
        if ndims(HFBA_S)==3
            HFBA_S = squeeze(mean(HFBA_S,2));
        end

        % ==========================================================
        % ★ 核心：trial_id 精确对齐两个脑区的 trial ★
        % ==========================================================
        [common_trial, idxA, idxS] = intersect(trial_id_A, trial_id_S);

        if isempty(common_trial)
            fprintf('⚠ 被试 %s 无共同 trial，跳过\n', ptid);
            continue;
        end

        HFBA_A = HFBA_A(:, idxA);  % T×N_common
        HFBA_S = HFBA_S(:, idxS);

        % ==========================================================
        % ★ 用 PEAK 替代 MEAN：每个 trial 一个 peak 值 ★
        % ==========================================================

        % --- A) 最大正峰（最常用，适合 HFBA 是“激活增大”的假设）---
        peak_A = max(HFBA_A(stim_idx,:), [], 1);   % 1×trial
        peak_S = max(HFBA_S(stim_idx,:), [], 1);

        % --- B) 绝对峰值（若你允许负向也代表强响应，用这个）---
        % peak_A = max(abs(HFBA_A(stim_idx,:)), [], 1);
        % peak_S = max(abs(HFBA_S(stim_idx,:)), [], 1);

        HFBA_Amy_all = [HFBA_Amy_all, peak_A];
        HFBA_SMG_all = [HFBA_SMG_all, peak_S];
    end

    %% ---- 汇总并计算相关性（默认 Pearson） ----
    [r, p] = corr(HFBA_Amy_all', HFBA_SMG_all', 'Type','Pearson');
    fprintf('  → 汇总 trial: %d, r = %.4f, p = %.4g\n', numel(HFBA_Amy_all), r, p);

    %% ---- 绘图 ----
    subplot(1,3,c);
    scatter(HFBA_Amy_all, HFBA_SMG_all, 12, colors{c}, 'filled'); hold on;

    % 回归线
    poly = polyfit(HFBA_Amy_all, HFBA_SMG_all, 1);
    xx = linspace(min(HFBA_Amy_all), max(HFBA_Amy_all), 200);
    yy = polyval(poly, xx);
    plot(xx, yy, 'k', 'LineWidth', 1.5);

    xlabel('Amygdala peak HFBA (% change)');
    ylabel('SMG peak HFBA (% change)');
    title(sprintf('%s\nr = %.4f, p = %.4g', cond_labels{c}, r, p));
    grid on; axis square;
end

sgtitle('Trial-by-trial PEAK HFBA correlation: Amygdala vs SMG (trial_id aligned)');