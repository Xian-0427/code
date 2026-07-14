%% ================= Final PAC Batch Processing (Matched to Your HFBA Structure) =================
clear; clc;

%% ===== 被试列表 =====
subjects = {'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037','PT043',...
            'PT044','PT046','PT051','PT052','PT053','PT054','PT059'};

%% ===== PT → shortName 映射 =====
short_map = containers.Map;
short_map('PT005') = 'csy';
short_map('PT009') = 'wds';
short_map('PT011') = 'lw';
short_map('PT014') = 'lqf';
short_map('PT015') = 'ljd';
short_map('PT019') = 'hy';
short_map('PT028') = 'jys';
short_map('PT037') = 'slt';
short_map('PT043') = 'lyh';
short_map('PT044') = 'lqx';
short_map('PT046') = 'zyh';
short_map('PT051') = 'abdl';
short_map('PT052') = 'tjm';
short_map('PT053') = 'ljx';
short_map('PT054') = 'zzh';
short_map('PT059') = 'lyl';

%% ===== ROI 通道表（你给的原始版本） =====
amyg_map = containers.Map;
amyg_map('PT005') = [44,45,46];
amyg_map('PT009') = [16,17,18];
amyg_map('PT011') = [6,7,8,9,58,59,60,61,62];
amyg_map('PT014') = [121,122,123];
amyg_map('PT015') = [82,83,84,85];
amyg_map('PT019') = [51,52,53,54,139,140,141,142,150,151,152,153];
amyg_map('PT028') = [];
amyg_map('PT037') = [175,176,177,178];
amyg_map('PT043') = [121,122,123,218,219];
amyg_map('PT044') = [];
amyg_map('PT046') = [45,46,47,48,49];
amyg_map('PT051') = [117,118,119,120,121];
amyg_map('PT052') = [191,192];
amyg_map('PT053') = [110,129];
amyg_map('PT054') = [];
amyg_map('PT059') = [204,205,206];

smg_map = containers.Map;
smg_map('PT005') = [23,24,26,27,28,29];
smg_map('PT009') = [72,73,80,81];
smg_map('PT011') = [];
smg_map('PT014') = [63,68,69];
smg_map('PT015') = [];
smg_map('PT019') = [38,43,44,48];
smg_map('PT028') = [138,139,143,144,146];
smg_map('PT037') = [60,61,62,63];
smg_map('PT043') = [];
smg_map('PT044') = [27,31,212,213,214,216];
smg_map('PT046') = [91,92,96];
smg_map('PT051') = [];
smg_map('PT052') = [179,180,181,182,187];
smg_map('PT053') = [56,57,61,62,64,171,172,173,175];
smg_map('PT054') = [91,92,93,94];
smg_map('PT059') = [70,71,72];

%% ===== 路径设定 =====
path_epoch = 'D:\颜色审美\epoched\';
path_hfba  = 'D:\颜色审美\test1_基于lzx预处理\';

path_out = 'D:\颜色审美\PAC\PAC_results_1~20hz\';
if ~exist(path_out,'dir'), mkdir(path_out); end

conds = {'like','neutral','dislike'};
fs = 2000;

%% ===== PAC 模式 =====
mode = 'scan';   % summary = PAC(1–5Hz); scan = PAC(1–20Hz)
% mode = 'scan';

%% ===== group result =====
groupPAC = struct();

for ci = 1:numel(conds)
    cond = conds{ci};
    fprintf("\n================ Condition: %s ================\n", cond);

    PAC_Amyg_to_SMG = cell(numel(subjects),1);
    PAC_SMG_to_Amyg = cell(numel(subjects),1);

    for si = 1:numel(subjects)

        PT = subjects{si};
        shortName = short_map(PT);

        fprintf("\n---- Processing %s (%s) ----\n", PT, shortName);

        %% ===== 1. 加载 epoched raw（全脑通道） =====
        epoch_file = fullfile(path_epoch, sprintf('%s_2000_%s_epoch_raw.mat', shortName, cond));
        if ~exist(epoch_file,'file')
            warning("⚠ epoch 文件不存在: %s", epoch_file);
            continue;
        end

        tmp = load(epoch_file);
        raw_epoch = tmp.out;   % out: time × chan × trial

        [T, nChan, nTrial] = size(raw_epoch);
        fprintf("  epoch: [%d × %d × %d]\n", T, nChan, nTrial);

        %% ===== 2. 提取 ROI phase，用 ROI 通道平均 ======
        amyg_ch = amyg_map(PT);
        smg_ch  = smg_map(PT);

        if isempty(amyg_ch) || isempty(smg_ch)
            fprintf("⚠ %s 无 ROI 通道，跳过\n", PT);
            continue;
        end

        amyg_epoch = squeeze(mean(raw_epoch(:, amyg_ch, :), 2));  % time × trial
        smg_epoch  = squeeze(mean(raw_epoch(:, smg_ch , :), 2));

        %% ===== 3. 加载 HFBA（你的变量名是 HFBA） =====
        hf1 = fullfile(path_hfba,'Amygdala','HFBA_trial', sprintf('%s_2000_%s_HFBA.mat', PT, cond));
        hf2 = fullfile(path_hfba,'supramarginal','HFBA_trial', sprintf('%s_2000_%s_HFBA.mat', PT, cond));

        if ~exist(hf1,'file') || ~exist(hf2,'file')
            warning("⚠ HFBA 文件缺失: %s 或 %s", hf1, hf2);
            continue;
        end

        H1 = load(hf1);
        H2 = load(hf2);

        % === 你的 HFBA 变量名就是 HFBA ===
        HFBA1 = H1.HFBA;   % 4000 × Nch × trial
        HFBA2 = H2.HFBA;

        % 取 ROI 内通道平均 → 得到 gamma 振幅（time × trial）
        gamma1 = squeeze(mean(HFBA1, 2));
        gamma2 = squeeze(mean(HFBA2, 2));

        %% ===== 4. PAC 计算 =====
        switch mode
            case 'summary'
                PAC_Amyg_to_SMG{si} = compute_PACz_summary(amyg_epoch, gamma2, fs, [1 5]);
                PAC_SMG_to_Amyg{si} = compute_PACz_summary(smg_epoch , gamma1, fs, [1 5]);

            case 'scan'
                PAC_Amyg_to_SMG{si} = compute_PACz_scan(amyg_epoch, gamma2, fs, 1:20);
                PAC_SMG_to_Amyg{si} = compute_PACz_scan(smg_epoch , gamma1, fs, 1:20);
        end

        %% ===== 5. 保存单被试结果 =====
        save(fullfile(path_out, sprintf('%s_%s_PAC_%s.mat', PT, cond, mode)), ...
            'PAC_Amyg_to_SMG','PAC_SMG_to_Amyg');
    end

    groupPAC.(cond).Amygdala_to_SMG = PAC_Amyg_to_SMG;
    groupPAC.(cond).SMG_to_Amygdala = PAC_SMG_to_Amyg;
end

save(fullfile(path_out, sprintf('group_PAC_results_%s.mat', mode)), 'groupPAC');

fprintf("\n🎉 PAC 批处理完成（模式 = %s）\n", mode);

function PACz_value = compute_PACz_summary(epoch_phase, gamma_amp, fs, lf_range)
% epoch_phase: time × trial  （低频相位用的原始宽带信号）
% gamma_amp  : time × trial  （高频振幅，用 HFBA 平均后的）
% fs         : 采样率
% lf_range   : 低频范围，例如 [1 5]

nTrial = size(epoch_phase,2);
PACz_all = zeros(nTrial,1);

% 低频滤波器
[b,a] = butter(4, lf_range/(fs/2), 'bandpass');

for tr = 1:nTrial
    x = epoch_phase(:,tr);
    g = gamma_amp(:,tr);

    % 低频相位
    lf = filtfilt(b,a,x);
    lf_phase = angle(hilbert(lf));

    % 原始 PAC
    PAC_real = abs(mean(g .* exp(1i * lf_phase)));

    % permutation 生成 PACz
    nPerm = 200;
    PAC_perm = zeros(nPerm,1);
    for p = 1:nPerm
        idx = randperm(length(g));
        PAC_perm(p) = abs(mean(g(idx) .* exp(1i * lf_phase)));
    end

    PACz_all(tr) = (PAC_real - mean(PAC_perm)) / std(PAC_perm);
end

PACz_value = mean(PACz_all);
end

function PACz_matrix = compute_PACz_scan(epoch_phase, gamma_amp, fs, lf_list)
% epoch_phase: time × trial
% gamma_amp  : time × trial
% lf_list    : 要扫描的中心频率列表，例如 1:20

nTrial = size(epoch_phase,2);
PACz_matrix = zeros(numel(lf_list), 1);

for fi = 1:numel(lf_list)
    f0 = lf_list(fi);
    lf_range = [f0-1, f0+1];
    lf_range(1) = max(1, lf_range(1));  % 不低于 1 Hz

    [b,a] = butter(4, lf_range/(fs/2), 'bandpass');

    PACz_all = zeros(nTrial,1);

    for tr = 1:nTrial
        x = epoch_phase(:,tr);
        g = gamma_amp(:,tr);

        lf = filtfilt(b,a,x);
        lf_phase = angle(hilbert(lf));

        PAC_real = abs(mean(g .* exp(1i * lf_phase)));

        nPerm = 200;
        PAC_perm = zeros(nPerm,1);
        for p = 1:nPerm
            idx = randperm(length(g));
            PAC_perm(p) = abs(mean(g(idx) .* exp(1i * lf_phase)));
        end

        PACz_all(tr) = (PAC_real - mean(PAC_perm)) / std(PAC_perm);
    end

    PACz_matrix(fi) = mean(PACz_all);
end
end