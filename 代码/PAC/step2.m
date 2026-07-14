%% ================================================================
%   CFC PAC 2D：多被试 × 多条件 × 两方向（Amyg↔SMG）
%   已加入 0~1.5 s 时间窗裁剪（论文方法）
% ================================================================
clear; clc;

%% ===== 条件 & 方向 =====
conds = {'like','neutral','dislike'};
directions = {'Amyg2SMG','SMG2Amyg'};   % 两个方向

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
root_roi   = 'D:\颜色审美\test1_基于lzx预处理\';

%% ===== PAC 参数 =====
fs = 2000;
LF_list = 1:20;           % 低频相位 1–20 Hz
HF_edges = 70:10:140;     % 高频子带（你可改为 80:10:150）

%% =====================================================================
%                三条件 × 两方向：双层循环开始
%% =====================================================================
for di = 1:numel(directions)
    direction = directions{di};
    fprintf('\n\n==============================\n');
    fprintf(' 处理方向：%s\n', direction);
    fprintf('==============================\n');

    for ci = 1:numel(conds)
        cond = conds{ci};
        fprintf('\n===== 条件：%s =====\n', cond);

        all_CFC = {};

        % ---------- 被试循环 ----------
        for si = 1:numel(subjects)

            PT = subjects{si};
            shortName = short_map(PT);
            fprintf(' → 被试 %s (%s)\n', PT, shortName);

            % ------- 根据方向选择 phase ROI 与 amplitude ROI -------
            if strcmp(direction, 'Amyg2SMG')
                phase_ch = amyg_map(PT);
                amp_ch   = smg_map(PT);
                perc_dir = fullfile(root_roi, 'supramarginal', 'perchange');
            else
                phase_ch = smg_map(PT);
                amp_ch   = amyg_map(PT);
                perc_dir = fullfile(root_roi, 'Amygdala', 'perchange');
            end

            if isempty(phase_ch) || isempty(amp_ch)
                fprintf('   ⚠ ROI 缺失，跳过\n'); 
                continue;
            end

            %% ---------------- Step 1：载入宽带 epoched 数据 ----------------
            f_epoch = fullfile(path_epoch, sprintf('%s_2000_%s_epoch_raw.mat', shortName, cond));
            if ~exist(f_epoch,'file')
                fprintf('   ⚠ 无 epoched 文件，跳过\n');
                continue;
            end

            E = load(f_epoch);
            raw_epoch = E.out;    % time × chan × trial

            % ===== 时间轴并选择 0~1.5s =====
            T = size(raw_epoch,1);
            time = (0:T-1)/fs - 0.5;         % epoch 原始为 -0.5~1.5 s
            idx_toi = time >= 0 & time <= 1.5;

            % ===== Phase ROI 求平均 + 裁剪 =====
            epoch_phase = squeeze(mean(raw_epoch(:, phase_ch, :), 2));   % T × trial
            epoch_phase = epoch_phase(idx_toi, :);                        % Ttoi × trial

            %% ---------------- Step 2：载入 HF 振幅多子带 ----------------
            HFBA_multi = build_HFBA_multi(perc_dir, PT, cond, HF_edges);
            if isempty(HFBA_multi)
                fprintf('   ⚠ 无 HFBA_multi，跳过\n');
                continue;
            end

            HFBA_multi = HFBA_multi(idx_toi, :, :);   % Ttoi × nHF × trial

            %% ---------------- Step 3：计算 CFC PAC 2D ----------------
            CFC_mat = compute_CFC_PAC_multi(epoch_phase, HFBA_multi, fs, LF_list);
            all_CFC{end+1} = CFC_mat;   % 保存单被试
        end

        % ------- group 平均 -------
        if isempty(all_CFC)
            warning('⚠ 无可用被试：%s %s', cond, direction);
            continue;
        end

        nSub = numel(all_CFC);
        CFC_group = zeros(size(all_CFC{1}));
        for ii = 1:nSub
            CFC_group = CFC_group + all_CFC{ii};
        end
        CFC_group = CFC_group / nSub;

        %% ===== 保存结果 =====
        saveName = sprintf('CFC_temp_%s_%s.mat', cond, direction);
        save(saveName, 'CFC_group', 'LF_list', 'HF_edges', 'cond', 'nSub');
        fprintf('✔ 已保存：%s\n', saveName);
    end
end

fprintf('\n🎉🎉 所有条件×方向的 CFC PAC 2D 计算完成！（已包含 0~1.5s 裁剪）\n');


%% ================== 辅助函数 ====================
function HFBA_multi = build_HFBA_multi(roi_perc_dir, PT, cond, band_edges)
nHF = numel(band_edges)-1;
HFBA_multi = [];
for bi = 1:nHF
    f1 = band_edges(bi);
    f2 = band_edges(bi+1);
    fname = sprintf('%s_2000_%s_epoch_%d_%d_perc.mat', PT, cond, f1, f2);
    fpath = fullfile(roi_perc_dir, fname);
    if ~exist(fpath,'file')
        continue;
    end
    S = load(fpath);
    pc_mean = squeeze(mean(S.per_change_dat,2)); % time × trial
    [T, nTrial] = size(pc_mean);
    if isempty(HFBA_multi)
        HFBA_multi = nan(T,nHF,nTrial);
    end
    HFBA_multi(:,bi,:) = pc_mean;
end
end


function PACmat = compute_CFC_PAC_multi(epoch_phase, HFBA_multi, fs, LF_list)
[T, nHF, nTrial] = size(HFBA_multi);
nLF = numel(LF_list);
PACmat = zeros(nLF,nHF);

for li = 1:nLF
    f0 = LF_list(li);
    lf_range = [max(1,f0-1) f0+1];
    [b,a] = butter(4, lf_range/(fs/2), 'bandpass');

    % ========== 计算低频相位（每 trial） ==========
    lf_phase = zeros(T,nTrial);
    for tr = 1:nTrial
        x = epoch_phase(:,tr);
        x = x - mean(x);
        if std(x)<1e-10, x = x + randn(size(x))*1e-6; end
        lf = filtfilt(b,a,x/std(x));
        lf_phase(:,tr) = angle(hilbert(lf));
    end

    % ========== 计算 PACz (trial-level → mean) ==========
    for hi = 1:nHF
        g_all = squeeze(HFBA_multi(:,hi,:));   % time × trial
        PACz = zeros(nTrial,1);

        for tr = 1:nTrial
            g  = g_all(:,tr);
            ph = lf_phase(:,tr);

            PAC_real = abs(mean(g.*exp(1i*ph)));

            % -- permutation 生成 null 分布
            PAC_perm = zeros(200,1);
            for p = 1:200
                PAC_perm(p) = abs(mean(g(randperm(end)).*exp(1i*ph)));
            end

            PACz(tr) = (PAC_real - mean(PAC_perm)) / std(PAC_perm);
        end

        PACmat(li,hi) = mean(PACz);
    end
end
end