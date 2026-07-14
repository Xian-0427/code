%% =====================================================================
%  Step 2 — Sliding-window PLV (Morlet Wavelet, 超快速版)
%  ★ Phase extraction via Morlet wavelet (1–20 Hz)
%  ★ PLV(f,t) + PLV(t) 输出
%  ★ 完全对齐论文 Fig.4A 方法
% =====================================================================

clear; clc;

%% ===== 基本参数 =====
fs = 2000;
conds = {'like','neutral','dislike'};
foi = 1:20;                  % 1–20 Hz
nFreq = numel(foi);

time_start = -0.5;
time_end   =  1.5;
epoch_len = (time_end - time_start) * fs;

%% ===== Sliding window 参数（论文风格） =====
win_len  = 0.30;             % 300 ms
win_step = 0.05;             % 50 ms

win_smp  = round(win_len  * fs);
step_smp = round(win_step * fs);

%% ===== 路径 =====
root_epoch = 'D:\颜色审美\epoched\';
path_step1_amyg = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_trial\responsive_paper_final\';
path_step1_smg  = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_trial\responsive_paper_final\';

out_dir = 'D:\颜色审美\PLV\bestChannel_sliding_wavelet\';
if ~exist(out_dir,'dir'), mkdir(out_dir); end

%% ===== 被试 short 映射 =====
subjects = {'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037','PT043',...
            'PT044','PT046','PT051','PT052','PT053','PT054','PT059'};

short_map = containers.Map;
short_map('PT005')='csy'; short_map('PT009')='wds'; short_map('PT011')='lw';
short_map('PT014')='lqf'; short_map('PT015')='ljd'; short_map('PT019')='hy';
short_map('PT028')='jys'; short_map('PT037')='slt'; short_map('PT043')='lyh';
short_map('PT044')='lqx'; short_map('PT046')='zyh'; short_map('PT051')='abdl';
short_map('PT052')='tjm'; short_map('PT053')='ljx'; short_map('PT054')='zzh';
short_map('PT059')='lyl';

%% ===== ROI map（全脑通道编号）=====
amyg_map = containers.Map;
amyg_map('PT005')=[44,45,46];   amyg_map('PT009')=[16,17,18];
amyg_map('PT011')=[6,7,8,9,58,59,60,61,62];
amyg_map('PT014')=[121,122,123]; amyg_map('PT015')=[82,83,84,85];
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


%% =====================================================================
%                         主循环
% =====================================================================

for si = 1:numel(subjects)

    sub = subjects{si};
    fprintf('\n=====================================================\n');
    fprintf('                 被试 %s\n', sub);
    fprintf('=====================================================\n');

    short = short_map(sub);

    amyg_list = amyg_map(sub);
    smg_list  = smg_map(sub);

    if isempty(amyg_list) || isempty(smg_list)
        fprintf('⚠️ %s ROI 无通道，跳过\n', sub);
        continue;
    end

    % Step1 best channels
    bestA_idx = load(fullfile(path_step1_amyg, sprintf('%s_bestChannel.mat', sub))).out.best_channel;
    bestS_idx = load(fullfile(path_step1_smg,  sprintf('%s_bestChannel.mat', sub))).out.best_channel;

    chanA = amyg_list(bestA_idx);
    chanB = smg_list(bestS_idx);

    fprintf('→ best 通道: Amyg = %d, SMG = %d\n', chanA, chanB);

    %% ==================== 条件循环 ======================
    for ci = 1:numel(conds)

        cond = conds{ci};
        fprintf('   ▸ 处理 %s...\n', cond);

        % 读取 epoch
        f_epoch = fullfile(root_epoch, sprintf('%s_2000_%s_epoch_raw.mat', short, cond));
        if ~exist(f_epoch,'file')
            fprintf('      ⚠ epoch 缺失\n');
            continue;
        end

        S = load(f_epoch);
        data_raw = S.out;               % T × chan × trial
        [T, C, Ntrl] = size(data_raw);

        %% ============= Step 1：Morlet 小波相位提取 =============
        % 输出矩阵：phaseA(f,t,tr), phaseB(f,t,tr)
        phaseA = zeros(nFreq, T, Ntrl);
        phaseB = zeros(nFreq, T, Ntrl);

        for fi = 1:nFreq
            f0 = foi(fi);
            w = 6;   % Morlet width（6~7 是 EEG 标准）
            
            s = w / (2*pi*f0);   % 小波尺度
            t_wav = -3*s : 1/fs : 3*s;
            morlet = exp(2i*pi*f0*t_wav) .* exp(-t_wav.^2/(2*s^2));

            for tr = 1:Ntrl
                sigA = squeeze(data_raw(:, chanA, tr));
                sigB = squeeze(data_raw(:, chanB, tr));

                convA = conv(sigA, morlet, 'same');
                convB = conv(sigB, morlet, 'same');

                phaseA(fi,:,tr) = angle(convA);
                phaseB(fi,:,tr) = angle(convB);
            end
        end

        %% ============= Step 2：计算 PLV(f,t) =============
        PLV_tf = zeros(nFreq, T);

        for fi = 1:nFreq
            dphi = squeeze(phaseA(fi,:,:) - phaseB(fi,:,:));  % [time × trial]
            PLV_tf(fi,:) = abs(mean(exp(1i * dphi),2));       % trial 平均
        end

        %% ============= Step 3：Sliding window 平滑 → PLV(f,t_window) =============
        t_vec = time_start : win_step : (time_end - win_len);
        nWin = numel(t_vec);

        PLV_smooth = zeros(nFreq, nWin);

        for wi = 1:nWin
            t0 = round( (t_vec(wi)-time_start) * fs ) + 1;
            tidx = t0 : t0 + win_smp - 1;
            PLV_smooth(:,wi) = mean(PLV_tf(:,tidx), 2);
        end

        %% collapse freq → 得到 Fig.4A 曲线
        PLV_t = mean(PLV_smooth,1);   % 1 × time_window

        %% 保存
        out = struct();
        out.sub  = sub;
        out.cond = cond;
        out.chanA = chanA;
        out.chanB = chanB;

        out.freq  = foi;
        out.time  = t_vec;
        out.PLV_tf = PLV_smooth;      % F × T
        out.PLV_t  = PLV_t;           % 1 × T

        save(fullfile(out_dir, sprintf('%s_%s_PLV_wavelet.mat', sub, cond)), "out");

        fprintf('      ✔ 完成 %s\n', cond);
    end
end

fprintf('\n🎯 Step2（Morlet Wavelet PLV）已全部完成！输出路径：%s\n', out_dir);