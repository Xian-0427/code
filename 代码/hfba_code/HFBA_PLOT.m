%% ========== Trial-by-trial HFBA correlation (A路线：不Z-score，trial独立) ==========
clear; clc;

%% === 路径设置 ===
path_Amy = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_top6_mid9_bottom6\';
path_SMG = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_top6_mid9_bottom6\';

conds        = {'like','neutral','dislike'};
cond_labels  = {'Like','Neutral','Dislike'};
colors       = {[0.8 0.2 0.2], [0.4 0.4 0.4], [0.2 0.4 0.8]};

fs = 2000;
t  = linspace(-0.5,1.5,4000);
stim_idx = (t >= 0 & t <= 1.5);

figure('Color','w','Position',[200 200 1050 350]);

for c = 1:3
    cond = conds{c};

    files_Amy = dir(fullfile(path_Amy, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));
    files_SMG = dir(fullfile(path_SMG, sprintf('PT*_%d_%s_HFBA.mat', fs, cond)));

    HFBA_Amy_all = [];
    HFBA_SMG_all = [];

    fprintf('\n=== 条件: %s ===\n', cond);

    %% ---- 遍历被试 ----
    for f = 1:length(files_Amy)

        nameA = files_Amy(f).name;
        ptid  = regexp(nameA,'(PT\d+)','match','once');

        idxS = contains({files_SMG.name}, ptid);
        if ~any(idxS); continue; end

        SA = load(fullfile(files_Amy(f).folder, nameA));
        SS = load(fullfile(files_SMG(idxS).folder, files_SMG(idxS).name));

        HFBA_A = SA.HFBA;
        HFBA_S = SS.HFBA;

        trial_id_A = SA.trial_id;
        trial_id_S = SS.trial_id;

        % ---- 统一成 T × trial ----
        if ndims(HFBA_A)==3
            HFBA_A = squeeze(mean(HFBA_A,2));
        end
        if ndims(HFBA_S)==3
            HFBA_S = squeeze(mean(HFBA_S,2));
        end

        % ---- trial_id 对齐 ----
        [~, idxA, idxS] = intersect(trial_id_A, trial_id_S);
        if isempty(idxA); continue; end

        HFBA_A = HFBA_A(:,idxA);
        HFBA_S = HFBA_S(:,idxS);

        % ---- 刺激期 mean HFBA（和他描述一致）----
        mean_A = mean(HFBA_A(stim_idx,:),1);
        mean_S = mean(HFBA_S(stim_idx,:),1);

        HFBA_Amy_all = [HFBA_Amy_all, mean_A];
        HFBA_SMG_all = [HFBA_SMG_all, mean_S];
    end

    %% ---- 线性回归（而不是Z-score相关）----
    mdl = fitlm(HFBA_Amy_all, HFBA_SMG_all);

    r = sqrt(mdl.Rsquared.Ordinary);
    if mdl.Coefficients.Estimate(2) < 0
        r = -r;
    end
    p = mdl.Coefficients.pValue(2);

    fprintf('  → trials=%d, r≈%.4f, p=%.4g\n', ...
        numel(HFBA_Amy_all), r, p);

    %% ---- 绘图：散点 + 回归线 + 95% CI ----
    subplot(1,3,c); hold on;
    scatter(HFBA_Amy_all, HFBA_SMG_all, 12, colors{c}, 'filled');

    xx = linspace(min(HFBA_Amy_all), max(HFBA_Amy_all), 200)';
    [yhat, yCI] = predict(mdl, xx);

    plot(xx, yhat, 'k', 'LineWidth', 2);
    fill([xx; flipud(xx)], [yCI(:,1); flipud(yCI(:,2))], ...
         colors{c}, 'FaceAlpha',0.2, 'EdgeColor','none');

    xlabel('Amygdala mean HFBA (% change)');
    ylabel('SMG mean HFBA (% change)');
    title(sprintf('%s\nr = %.3f, p = %.4g', cond_labels{c}, r, p));

    grid on; axis square;
end

sgtitle('Trial-by-trial HFBA correlation (A路线：trial treated as independent)');