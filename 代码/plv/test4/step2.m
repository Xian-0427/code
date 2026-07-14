%% ===============================================================
% Step 2 — Optimized 4–14 Hz Phase Extraction (Downsample + FIRWS)
% 作者：ChatGPT + WJM（2025）
%
% 输出：
%   subj_phase_4_14Hz_400Hz.mat
%
% ===============================================================

clear; clc;
ft_defaults;

%% ===== 9 名有效被试 =====
subjects = {'PT005','PT009','PT014','PT019','PT037',...
            'PT046','PT052','PT053','PT059'};

%% ===== short 名映射（你之前给的） =====
short_map = containers.Map;
short_map('PT005')='csy'; short_map('PT009')='wds'; short_map('PT011')='lw';
short_map('PT014')='lqf'; short_map('PT015')='ljd'; short_map('PT019')='hy';
short_map('PT028')='jys'; short_map('PT037')='slt'; short_map('PT043')='lyh';
short_map('PT044')='lqx'; short_map('PT046')='zyh'; short_map('PT051')='abdl';
short_map('PT052')='tjm'; short_map('PT053')='ljx'; short_map('PT054')='zzh';
short_map('PT059')='lyl';

%% ===== ROI 映射表（直接贴你之前那一段） =====
amyg_map = containers.Map;
amyg_map('PT005')=[44,45,46];
amyg_map('PT009')=[16,17,18];
amyg_map('PT011')=[6,7,8,9,58,59,60,61,62];
amyg_map('PT014')=[121,122,123];
amyg_map('PT015')=[82,83,84,85];
amyg_map('PT019')=[51,52,53,54,139,140,141,142,150,151,152,153];
amyg_map('PT028')=[];
amyg_map('PT037')=[175,176,177,178];
amyg_map('PT043')=[121,122,123,218,219];
amyg_map('PT044')=[];
amyg_map('PT046')=[45,46,47,48,49];
amyg_map('PT051')=[117,118,119,120,121];
amyg_map('PT052')=[191,192];
amyg_map('PT053')=[110,129];
amyg_map('PT054')=[];
amyg_map('PT059')=[204,205,206];

smg_map = containers.Map;
smg_map('PT005')=[23,24,26,27,28,29];
smg_map('PT009')=[72,73,80,81];
smg_map('PT011')=[];
smg_map('PT014')=[63,68,69];
smg_map('PT015')=[];
smg_map('PT019')=[38,43,44,48];
smg_map('PT028')=[138,139,143,144,146];
smg_map('PT037')=[60,61,62,63];
smg_map('PT043')=[];
smg_map('PT044')=[27,31,212,213,214,216];
smg_map('PT046')=[91,92,96];
smg_map('PT051')=[];
smg_map('PT052')=[179,180,181,182,187];
smg_map('PT053')=[56,57,61,62,64,171,172,173,175];
smg_map('PT054')=[91,92,93,94];
smg_map('PT059')=[70,71,72];

%% ===== 路径 =====
epoch_dir     = 'D:\颜色审美\epoched\';
amyg_best_dir = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_trial\responsive_paper_final\';
smg_best_dir  = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_trial\responsive_paper_final\';
out_dir       = 'D:\颜色审美\PLV\test4\4~14hz\PLV_phase_bestChan\';
if ~exist(out_dir,'dir'), mkdir(out_dir); end

conds = {'like','neutral','dislike'};
fs_raw = 2000;
time_raw = linspace(-0.5, 1.5, 4000);

%% ===============================================================
% 主循环
% ===============================================================
for si = 1:numel(subjects)
    subj  = subjects{si};
    short = short_map(subj);

    fprintf('\n===== Step2 Processing %s =====\n', subj);

    %% -------- 读取 ROI 通道编号 --------
    A_list = amyg_map(subj);
    S_list = smg_map(subj);

    if isempty(A_list) || isempty(S_list)
        fprintf('  缺少 ROI，跳过此被试。\n');
        continue;
    end

    %% -------- 读取 Best-channel 文件（Amygdala） --------
    fA = load(fullfile(amyg_best_dir, [subj '_bestChannel.mat']));
    best_idx_A = fA.out.best_channel;
    bestA = A_list(best_idx_A);       % 真实通道号
    fprintf('  Amyg best = ch %d\n', bestA);

    %% -------- 读取 Best-channel 文件（SMG） --------
    fS = load(fullfile(smg_best_dir, [subj '_bestChannel.mat']));
    best_idx_S = fS.out.best_channel;
    bestS = S_list(best_idx_S);
    fprintf('  SMG best = ch %d\n', bestS);

    %% -------- 读取三个条件的epoch原始数据 --------
    ROI1 = struct(); ROI2 = struct();

    for ci = 1:numel(conds)
        cond = conds{ci};
        ftmp = load(fullfile(epoch_dir, sprintf('%s_2000_%s_epoch_raw.mat',short,cond)));
        X = ftmp.out;     % (4000 × ch × trials)

        ROI1.(cond) = squeeze(X(:, bestA, :))';  % trial × time
        ROI2.(cond) = squeeze(X(:, bestS, :))';
    end

    %% -------- 构建 FieldTrip raw 结构 --------
    ROI1_ft = to_ft_struct(ROI1, time_raw, fs_raw, conds);
    ROI2_ft = to_ft_struct(ROI2, time_raw, fs_raw, conds);

    %% ===============================================================
    % Step2-核心优化步骤：先下采样（2000 → 400 Hz）
    % ===============================================================
    cfg_rs = [];
    cfg_rs.resamplefs = 400;    % ← 核心！！
    cfg_rs.detrend    = 'no';

    ROI1_ds = ft_resampledata(cfg_rs, ROI1_ft);
    ROI2_ds = ft_resampledata(cfg_rs, ROI2_ft);

    time_ds = ROI1_ds.time{1};
    fs_ds   = ROI1_ds.fsample;

    %% ===============================================================
    % Step2-滤波：FIRWS (4–14 Hz)
    % ===============================================================
    cfg_bp = [];
    cfg_bp.bpfilter        = 'yes';
    cfg_bp.bpfreq          = [4 14];
    cfg_bp.bpfilttype      = 'firws';
    cfg_bp.bpfiltdir       = 'twopass';
    cfg_bp.bpinstabilityfix = 'split';
    cfg_bp.hilbert         = 'angle';

    ROI1_phase = ft_preprocessing(cfg_bp, ROI1_ds);
    ROI2_phase = ft_preprocessing(cfg_bp, ROI2_ds);

    %% -------- 保存 --------
    save(fullfile(out_dir, [subj '_phase_4_14Hz_400Hz.mat']), ...
        'ROI1_phase','ROI2_phase','time_ds','fs_ds','conds','bestA','bestS');

    fprintf('  Saved %s_phase_4_14Hz_400Hz.mat\n', subj);
end

disp('===== Step2 全部完成 =====');


%% ===============================================================
% 辅助函数：将 trial×time 转 FT raw 格式
% ===============================================================
function data_ft = to_ft_struct(ROI, time, fs, conds)
    data_ft = [];
    data_ft.label = {'chan1'};
    data_ft.fsample = fs;
    data_ft.dimord  = 'rpt_chan_time';

    k = 0;
    for ci = 1:numel(conds)
        X = ROI.(conds{ci});   % trial × time
        nT = size(X,1);

        for ti = 1:nT
            k = k+1;
            data_ft.trial{k} = reshape(X(ti,:), [1, length(time)]);
            data_ft.time{k}  = time;
            data_ft.trialinfo(k,1) = ci;
        end
    end
end