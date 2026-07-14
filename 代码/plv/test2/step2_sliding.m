%% =====================================================================
%  Step 2 — Sliding-window PLV (1–20 Hz)
%  ★ 输出 PLV(f,t)，并可 collapse freq → PLV(t)（论文 Fig.4A 风格）
%  ★ 通道读取方式完全与 wPLI 一致
% =====================================================================

clear; clc;

%% ===== 参数 =====
fs = 2000;
conds = {'like','neutral','dislike'};
foi = 1:20;                  % PLV 频段
win_len  = 0.30;             % 300 ms 窗口
win_step = 0.05;             % 50 ms 步长

win_smp  = round(win_len  * fs);
step_smp = round(win_step * fs);

time_start = -0.5;
time_end   =  1.5;

%% ===== 路径 =====
root_epoch = 'D:\颜色审美\epoched\';
path_step1_amyg = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_trial\responsive_paper_final\';
path_step1_smg  = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_trial\responsive_paper_final\';

out_dir = 'D:\颜色审美\PLV\bestChannel_sliding\';
if ~exist(out_dir,'dir'); mkdir(out_dir); end

%% ===== 被试列表 & short name =====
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
%% ===== ROI 通道（全脑编号） =====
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

        % sliding window 时间点
        t_vec = time_start : win_step : (time_end - win_len);
        nWin = numel(t_vec);
        nFreq = numel(foi);

        % 输出矩阵
        PLV_tf = zeros(nFreq, nWin);

        %% =============== 滑动窗口 × trial 计算 ===============
        for wi = 1:nWin

            t0 = round( (t_vec(wi) - time_start) * fs ) + 1;
            tidx = t0 : t0 + win_smp - 1;

            % 每个 trial 的 PLV(f)
            plv_trial = zeros(nFreq, Ntrl);

            for tr = 1:Ntrl

                sigA = data_raw(tidx, chanA, tr);
                sigB = data_raw(tidx, chanB, tr);

                % 频率依次计算
                for fi = 1:nFreq
                    
                    f0 = foi(fi);

                    %% 方法 2：避免低频出错的频带选择
                    if f0 == 1
                        f_low = 1; f_high = 3;
                    elseif f0 == 2
                        f_low = 1; f_high = 4;
                    else
                        f_low = f0 - 1;
                        f_high = f0 + 1;
                    end

                    bp = bandpass([sigA sigB], [f_low f_high], fs);

                    phaA = angle(hilbert(bp(:,1)));
                    phaB = angle(hilbert(bp(:,2)));

                    dphi = phaA - phaB;

                    plv_trial(fi,tr) = abs(mean(exp(1i*dphi)));
                end
            end

            % trial 平均 → PLV(f, win)
            PLV_tf(:, wi) = mean(plv_trial,2);
        end

        %% collapse freq → 得到论文 Fig.4A 样式的 PLV(t)
        PLV_t = mean(PLV_tf, 1);

        %% 保存结果
        out = struct();
        out.sub = sub;
        out.cond = cond;
        out.chanA = chanA;
        out.chanB = chanB;
        out.freq = foi;
        out.time = t_vec;
        out.PLV_tf = PLV_tf;    % F × T
        out.PLV_t  = PLV_t;     % 1 × T

        save(fullfile(out_dir, sprintf('%s_%s_PLV_sliding.mat', sub, cond)), "out");

        fprintf('      ✔ 完成 %s\n', cond);
    end
end

fprintf('\n🎯 Step2 Sliding-window PLV 已全部完成！输出目录：%s\n', out_dir);