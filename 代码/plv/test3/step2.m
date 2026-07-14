%% ===============================================================
% Step2_PLV_phase_bestChannel.m
% ===============================================================
clear; clc;

% 1. 设置 FieldTrip 路径 (注意：这里填的是文件夹路径，不是文件)
ft_path = 'C:\Users\lzx\AppData\Roaming\MathWorks\MATLAB Add-Ons\Collections\FieldTrip(2)';

% 2. 加载路径
if exist(ft_path, 'dir')
    addpath(ft_path); 
    ft_defaults; 
else
    error(['找不到路径: ' ft_path]);
end

% 3. 补充 utilities (防止 ft_warning 报错)
if ~exist('ft_warning', 'file')
    addpath(fullfile(ft_path, 'utilities'));
end

%% ===== 有效被试（Amygdala+SMG 都存在的 9 个） =====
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

%% ===== 路径设置 =====
% Step1 epoch 数据
epoch_dir = 'D:\颜色审美\epoched\';

% 两个 ROI 的 bestChannel 路径
amyg_best_dir = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_trial\responsive_paper_final\';
smg_best_dir  = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_trial\responsive_paper_final\';

% Step2 输出
out_dir = 'D:\颜色审美\PLV\test3\1~20Hz\';
if ~exist(out_dir,'dir'), mkdir(out_dir); end

conds = {'like','neutral','dislike'};
fs    = 2000;
time  = linspace(-0.5, 1.5, 4000);

%% ===== 主循环 =====
for si = 1:numel(subjects)
    subj  = subjects{si};
    short = short_map(subj);

    fprintf('\n===== Step2 %s =====\n', subj);

    % --- ROI 通道列表 ---
    A_list = amyg_map(subj);
    S_list = smg_map(subj);
    if isempty(A_list) || isempty(S_list)
        fprintf('  缺少 ROI，跳过。\n');
        continue;
    end

    % --- 读取 Amygdala bestChannel ---
    fA = load(fullfile(amyg_best_dir, [subj '_bestChannel.mat']));
    idxA = fA.out.best_channel;        % 第几个 ROI 通道
    bestA = A_list(idxA);              % 真实通道号

    % --- 读取 SMG bestChannel ---
    fS = load(fullfile(smg_best_dir, [subj '_bestChannel.mat']));
    idxS = fS.out.best_channel;
    bestS = S_list(idxS);

    fprintf('  Amyg best = ch %d (idx %d in map)\n', bestA, idxA);
    fprintf('  SMG  best = ch %d (idx %d in map)\n', bestS, idxS);

    % --- 读取三个条件的 epoch 数据 ---
    ROI1 = struct();  % Amygdala trial×time
    ROI2 = struct();  % SMG trial×time

    for ci = 1:numel(conds)
        cond = conds{ci};
        fname = fullfile(epoch_dir, sprintf('%s_2000_%s_epoch_raw.mat', short, cond));
        tmp = load(fname);        % 变量名: out
        X = tmp.out;              % 4000 × ch × trials

        % 提取并转置：trial × time
        ROI1.(cond) = squeeze(X(:, bestA, :))';
        ROI2.(cond) = squeeze(X(:, bestS, :))';
    end

    % --- 转为 FieldTrip 结构 ---
    ROI1_ft = to_ft_struct(ROI1, time, fs, conds);
    ROI2_ft = to_ft_struct(ROI2, time, fs, conds);

    % --- 滤波 + Hilbert 相位 ---
    cfg = [];
    cfg.bpfilter = 'yes';
    cfg.bpfreq = [1 20];
    cfg.bpfilttype = 'firws';
    cfg.usefftfilt = 'yes';    % 使用 FFT 加速计算，否则 FIR 会很慢

    cfg.padding  = 10;
    cfg.padtype  = 'mirror';
    
    cfg.hilbert  = 'angle';

    ROI1_phase = ft_preprocessing(cfg, ROI1_ft);
    ROI2_phase = ft_preprocessing(cfg, ROI2_ft);

    % --- 保存 ---
    save(fullfile(out_dir, [subj '_phase_1_20Hz_bestChan.mat']), ...
         'ROI1_phase','ROI2_phase','time','fs','conds','bestA','bestS');

    fprintf('  Saved: %s\n', [subj '_phase_1_20Hz_bestChan.mat']);
end

%% ===== 辅助函数：转 FieldTrip 结构 =====
function data_ft = to_ft_struct(ROI, time, fs, conds)

    data_ft = [];
    data_ft.label = {'chan1'};       % 单通道
    data_ft.fsample = fs;
    data_ft.dimord = 'rpt_chan_time';

    k = 0;

    for ci = 1:numel(conds)
        trials = ROI.(conds{ci});   % trial × time
        nT = size(trials,1);

        for ti = 1:nT
            k = k + 1;

            % reshape 为 [chan × time]
            data_ft.trial{k} = reshape(trials(ti,:), [1, length(time)]);
            data_ft.time{k}  = time;

            data_ft.trialinfo(k,1) = ci;   % 条件编号：1/2/3
        end
    end
end