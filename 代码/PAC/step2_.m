%% ================================================================
%   PAC Step2 — 2D Cross-Frequency Coupling (LF phase × HF envelope)
%   ★ 使用真实 Hilbert envelope，而非 HFBA 百分比功率 ★
%   ★ 三条件 × 双方向 × 多被试
%   ★ 输出和论文一致的 PACz 2D 矩阵
% ================================================================
clear; clc;

%% ===== 条件 & 方向 =====
conds = {'like','neutral','dislike'};
directions = {'Amyg2SMG','SMG2Amyg'};

%% ===== 被试列表 =====
subjects = {'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037','PT043',...
            'PT044','PT046','PT051','PT052','PT053','PT054','PT059'};

%% ===== PT → shortName =====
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

%% ===== ROI 通道表 =====
%%% Amygdala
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

%%% SMG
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

%% ===== 路径 =====
path_epoch = 'D:\颜色审美\epoched\';

%% ===== PAC 参数 =====
fs = 2000;
LF_list = 1:20;              % 20 个低频相位
HF_edges = 70:10:150;        % 高频分段（70–150Hz）

%% ===============================================================
%                 三条件 × 两方向
%% ===============================================================
for di = 1:numel(directions)
    direction = directions{di};

    for ci = 1:numel(conds)
        cond = conds{ci};

        fprintf("\n===== %s → %s =====\n", direction, cond);

        all_CFC = {};

        for si = 1:numel(subjects)
            PT = subjects{si};
            shortName = short_map(PT);

            fprintf("→ %s\n", PT);

            %% === 选 phase 和 amp 脑区 ===
            if strcmp(direction,'Amyg2SMG')
                phase_ch = amyg_map(PT);
                amp_ch   = smg_map(PT);
            else
                phase_ch = smg_map(PT);
                amp_ch   = amyg_map(PT);
            end

            if isempty(phase_ch) || isempty(amp_ch)
                fprintf("  ⚠ 无 ROI，跳过\n");
                continue;
            end

            %% === 加载 epoch ===
            f_epoch = fullfile(path_epoch, sprintf('%s_2000_%s_epoch_raw.mat', shortName, cond));
            if ~exist(f_epoch,'file')
                fprintf("⚠ 无 epoch，跳过\n");
                continue;
            end

            tmp = load(f_epoch);
            raw_epoch = tmp.out;      % time × chan × trial

            %% === 时间窗（0~1.5s）====
            T = size(raw_epoch,1);
            time = (0:T-1)/fs - 0.5;
            idx_toi = time >= 0 & time <= 1.5;

            raw_epoch = raw_epoch(idx_toi,:,:);

            %% === 相位 ROI 信号平均 ===
            phase_sig = squeeze(mean(raw_epoch(:, phase_ch, :), 2));  % Ttoi × trial

            %% === 高频 envelope 提取（标准 PAC）===
            nHF = length(HF_edges)-1;
            nTrial = size(raw_epoch,3);
            HF_env = zeros(size(phase_sig,1), nHF, nTrial);

            for bi = 1:nHF
                f1 = HF_edges(bi);
                f2 = HF_edges(bi+1);

                [b_hf,a_hf] = butter(4,[f1 f2]/(fs/2));

                for tr = 1:nTrial
                    x = raw_epoch(:, amp_ch, tr);
                    x = mean(x,2);                 % ROI 平均
                    hf = filtfilt(b_hf,a_hf,x);    % bandpass
                    HF_env(:,bi,tr) = abs(hilbert(hf));  % envelope
                end
            end

            %% === 进入 PAC 计算 ===
            CFC_mat = compute_CFC_PAC_ENVELOPE(phase_sig, HF_env, fs, LF_list);

            all_CFC{end+1} = CFC_mat;
        end

        %% === group 平均 ===
        if isempty(all_CFC)
            warning("⚠ 本条件无被试有效：%s %s", cond, direction);
            continue;
        end

        CFC_group = mean(cat(3, all_CFC{:}), 3);
        save(sprintf('CFC_temp_%s_%s.mat', cond, direction), ...
             'CFC_group','LF_list','HF_edges');

        fprintf("✔ 保存 CFC_temp_%s_%s.mat\n", cond, direction);
    end
end


%% ================== PAC 核心函数 =======================
function PACmat = compute_CFC_PAC_ENVELOPE(phase_sig, HF_env, fs, LF_list)

[T, nHF, nTrial] = size(HF_env);
nLF = length(LF_list);

PACmat = zeros(nLF,nHF);

for li = 1:nLF
    f0 = LF_list(li);
    lf_range = [max(1,f0-1), f0+1];
    [b_lf,a_lf] = butter(4, lf_range/(fs/2));

    lf_phase = zeros(T, nTrial);
    for tr = 1:nTrial
        x = phase_sig(:,tr);
        x = filtfilt(b_lf,a_lf,x);
        lf_phase(:,tr) = angle(hilbert(x));
    end

    for hi = 1:nHF
        PACz = zeros(nTrial,1);

        for tr = 1:nTrial
            g  = squeeze(HF_env(:,hi,tr));
            ph = lf_phase(:,tr);

            PAC_real = abs(mean(g .* exp(1i*ph)));

            % ===== permutation PAC =====
            PAC_perm = zeros(200,1);
            for p = 1:200
                idx = randperm(length(g));
                PAC_perm(p) = abs(mean(g(idx).*exp(1i*ph)));
            end

            PACz(tr) = (PAC_real - mean(PAC_perm)) / std(PAC_perm);
        end

        PACmat(li,hi) = mean(PACz);
    end
end
end