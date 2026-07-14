%% ===============================================================
% Step3 — Compute PLV (Amygdala–SMG, 1–20 Hz phase from Step2)
%   - 三条件 like / neutral / dislike
%   - 使用 Lachaux 1999 定义：PLV(t) = |mean(exp(i*Δφ(t)))|
%   - 单被试结果 + Group-level 汇总
% ===============================================================

clear; clc;

% 9 名有效被试
subjects = {'PT005','PT009','PT014','PT019','PT037',...
            'PT046','PT052','PT053','PT059'};

phase_dir = 'D:\颜色审美\PLV\test3\1~20Hz\';   % Step2 输出
out_dir   = 'D:\颜色审美\PLV\test3\1~20Hz\PLV_results_bestChan\';
if ~exist(out_dir,'dir'), mkdir(out_dir); end

conds = {'like','neutral','dislike'};

% 预分配 group 结构（先空，循环里扩展）
GroupPLV.like    = [];
GroupPLV.neutral = [];
GroupPLV.dislike = [];

for si = 1:numel(subjects)
    subj = subjects{si};
    fprintf('\n====== Step3: %s ======\n', subj);

    %% 1. 读取 Step2 相位结果
    f = load(fullfile(phase_dir, [subj '_phase_1_20Hz_bestChan.mat']));
    ROI1_phase = f.ROI1_phase;   % FT 结构
    ROI2_phase = f.ROI2_phase;
    time       = f.time;

    % 使用 ROI1_phase.trialinfo 作为条件标签
    cond_idx = ROI1_phase.trialinfo;   % 1=like, 2=neutral, 3=dislike
    nTime    = numel(time);

    %% 2. 按条件拆分成 trial × time 的相位矩阵
    pha1 = struct(); pha2 = struct();

    for ci = 1:numel(conds)
        code = ci;   % 1/2/3
        this_trials = find(cond_idx == code);

        if isempty(this_trials)
            warning('  %s: 条件 %s 无 trial，填 NaN。', subj, conds{ci});
            pha1.(conds{ci}) = nan(1, nTime);
            pha2.(conds{ci}) = nan(1, nTime);
            continue;
        end

        % 将 cell 中的 [1×time] trial 拼成 [nTrial×time]
        tmp1 = cell2mat(ROI1_phase.trial(this_trials)');  % nTrial × time
        tmp2 = cell2mat(ROI2_phase.trial(this_trials)');  % nTrial × time

        pha1.(conds{ci}) = tmp1;
        pha2.(conds{ci}) = tmp2;
    end

    %% 3. 计算三条件 PLV 曲线（1×time）
    PLV = struct();
    for ci = 1:numel(conds)
        c = conds{ci};
        PLV.(c) = compute_plv(pha1.(c), pha2.(c));   % 1 × time
    end

    %% 4. 保存单被试结果
    save(fullfile(out_dir, [subj '_PLV_bestChan.mat']), ...
        'PLV', 'time', 'conds');

    %% 5. 堆叠到 group-level
    GroupPLV.like(si,:)    = PLV.like;
    GroupPLV.neutral(si,:) = PLV.neutral;
    GroupPLV.dislike(si,:) = PLV.dislike;
end

%% 6. 保存 group-level 结果
save(fullfile(out_dir, 'Group_PLV_bestChan.mat'), ...
    'GroupPLV', 'time', 'subjects', 'conds');

disp('=== Step3 PLV 计算完成 ===');


%% ====== 辅助函数：Lachaux 1999 PLV ======
function plv = compute_plv(phase1, phase2)
    % phase1 / phase2: [nTrial × nTime]
    % 如果是 NaN（无 trial），直接返回 NaN 行
    if any(size(phase1) == 1) && numel(phase1) ~= 0 ...
            && size(phase1,1) == 1 && all(isnan(phase1))
        plv = phase1;
        return;
    end

    dphi = phase1 - phase2;              % trial × time，相位差
    plv  = abs(mean(exp(1i*dphi), 1));   % 1 × time
end