%% === ROI-ROI PLV：杏仁核 vs 缘上回（低频） ===
clear; clc;

%% ===== 参数 =====
fs = 2000;
conds = {'like','neutral','dislike'};
subjects_short = {'csy','wds','lqf','hy','slt','zyh','tjm','ljx','lyl'}; 
% ↑ 用你自己的短名列表，能和文件名对应上就行

%% ===== 路径 =====
path_A = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\epoched_1~20Hz\';
path_S = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\epoched_1~20Hz\';
path_out = 'D:\颜色审美\test1_基于lzx预处理\PLV_Amyg_SMG\';
if ~exist(path_out,'dir'); mkdir(path_out); end

%% =====================================================================
%% ========================= 主循环：被试 × 条件 =======================
%% =====================================================================

for si = 1:length(subjects_short)
    sub_short = subjects_short{si};
    fprintf('\n========== 被试 %s ==========\n', sub_short);

    for ci = 1:length(conds)
        cond = conds{ci};
        fprintf('  → 条件: %s\n', cond);

        %% ===== 1. 构造文件名并加载两个 ROI 的低频数据 =====
        fname = sprintf('%s_%d_%s_epoch_lf.mat', sub_short, fs, cond);

        fA = fullfile(path_A, fname);
        fS = fullfile(path_S, fname);

        if ~isfile(fA)
            fprintf('    ⚠ 杏仁核缺少: %s\n', fA);
            continue;
        end
        if ~isfile(fS)
            fprintf('    ⚠ 缘上回缺少: %s\n', fS);
            continue;
        end

        SA = load(fA);   % data_lf_A
        SS = load(fS);   % data_lf_S

        data_lf_A = SA.data_lf;   % [T × nA × N]
        data_lf_S = SS.data_lf;   % [T × nS × N]

        [T, nA, N_A] = size(data_lf_A);
        [T2,nS, N_S] = size(data_lf_S);

        if T2 ~= T
            warning('    ⚠ 时间点不一致，跳过 %s - %s', sub_short, cond);
            continue;
        end

        % trial 数取两者最小，保证对齐
        if N_A ~= N_S
            error('❌ [%s-%s] trial mismatch: Amy=%d vs SMG=%d', ...
                sub_short, cond, N_A, N_S);
        end


        fprintf('    杏仁核: [%d × %d × %d], 缘上回: [%d × %d × %d]\n', ...
            T, nA, N_A, T2, nS, N_S);

        %% ===== 2. Hilbert 提取相位 =====
        % data_lf_*: [T × nChan × N]
        phiA = angle(hilbert(data_lf_A));   % [T × nA × N]
        phiS = angle(hilbert(data_lf_S));   % [T × nS × N]

        %% ===== 3. 计算每个通道对的 PLV(t) =====
        PLV_pairs = zeros(T, nA, nS);   % 每个通道对一条 PLV(t)

        for ia = 1:nA
            for is = 1:nS
                ph1 = squeeze(phiA(:, ia, :));   % [T × N]
                ph2 = squeeze(phiS(:, is, :));   % [T × N]

                dphi = ph1 - ph2;                % [T × N]
                % time-resolved PLV(t): 每个时间点跨 trial 平均
                PLV_t = abs( mean( exp(1i*dphi), 2 ) );   % [T × 1]
                PLV_pairs(:, ia, is) = PLV_t;
            end
        end

        %% ===== 4. 在通道对上取平均，得到 ROI-ROI PLV(t) =====
        PLV_t_mean = mean(PLV_pairs, [2 3], 'omitnan');    % [T × 1]

        %% ===== 5. 构造时间轴（按你的 epoch 设置：-0.5 ~ 1.5 s） =====
        t = linspace(-0.5, 1.5, T);

        %% ===== 6. 保存结果 =====
        out.PLV_pairs = PLV_pairs;      % [T × nA × nS]
        out.PLV_t_mean = PLV_t_mean;    % [T × 1]
        out.time = t(:);
        out.subject = sub_short;
        out.cond = cond;
        out.nA = nA;
        out.nS = nS;

        outname = fullfile(path_out, ...
            sprintf('%s_%s_PLV_Amyg_SMG.mat', sub_short, cond));
        save(outname, 'out','-v7.3');
        fprintf('    ✔ 保存: %s\n', outname);
    end
end

fprintf('\n🎯 杏仁核 vs 缘上回 PLV 计算完成！\n');