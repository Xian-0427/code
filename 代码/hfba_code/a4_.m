clear; clc;

%% === 路径与参数 ===
path_in  = 'D:\颜色审美\test1_基于lzx预处理\INS\perchange_top4_mid_bottom4\';   % 输入 *_perc.mat 文件夹
path_out = 'D:\颜色审美\test1_基于lzx预处理\INS\1HFBA_all_trial_top4_mid9_bottom4\';        % 输出 HFBA 文件夹
if ~exist(path_out,'dir'); mkdir(path_out); end

srate = 2000;
band_list = 70:10:150;
conds = {'like','neutral','dislike'};

% === 自动检测所有 PT 编号 ===
files = dir(fullfile(path_in, sprintf('PT*_%d_*perc.mat', srate)));
allNames = {files.name};
expr = '(PT\d{3,4})';
ptList = unique(regexp(strjoin(allNames), expr, 'match'));
fprintf('共检测到 %d 个被试: %s\n', numel(ptList), strjoin(ptList, ', '));

%% === 主循环：按每个 PT 被试遍历 ===
for iPt = 1:numel(ptList)
    ptid = ptList{iPt};
    fprintf('\n==== 被试 %s ====\n', ptid);

    for c = 1:numel(conds)
        cond = conds{c};
        fprintf('--- 条件: %s ---\n', cond);

        all_band_data = [];
        n_loaded = 0;

        for b = 1:numel(band_list)-1
            s_band = band_list(b);
            p_band = band_list(b+1);

            pattern = fullfile(path_in, ...
                sprintf('%s_%d_%s_epoch_%d_%d_perc.mat', ...
                ptid, srate, cond, s_band, p_band));
            eeg_file = dir(pattern);

            if isempty(eeg_file)
                fprintf('  [%d-%d Hz] 未找到\n', s_band, p_band);
                continue;
            end

            dataPath = fullfile(eeg_file(1).folder, eeg_file(1).name);
            S = load(dataPath);
            fn = fieldnames(S);
            eeg_data = S.(fn{1});    % 尺寸 T × channels × trials 或 T × trials

            fprintf('  [%d-%d Hz] 已加载: %s [%s]\n', ...
                s_band, p_band, eeg_file(1).name, num2str(size(eeg_data)));

            % ================================
            % ❗关键修改：不对 trial 维做平均
            % ================================
            if isempty(all_band_data)
                all_band_data = eeg_data;
            else
                if ~isequal(size(eeg_data), size(all_band_data))
                    warning('⚠ 尺寸不匹配，跳过该频带');
                    continue;
                end
                all_band_data = all_band_data + eeg_data;
            end

            n_loaded = n_loaded + 1;
        end

        if n_loaded == 0
            fprintf('❌ 无任何频带文件 (%s, %s)\n', ptid, cond);
            continue;
        end

        % === 多 band 平均（论文方法：先求 band 之间平均）
        all_band_data = all_band_data / n_loaded;   

        % ================================
        % ❗关键修改：不做 mean(...,3)
        % 输出保持 T × Ntrials
        % ================================

        HFBA = all_band_data;  % 直接输出，不平均 trial

        fprintf('  → HFBA 完成，输出尺寸: %s (跨 %d 个频带)\n', ...
            num2str(size(HFBA)), n_loaded);

        % === 保存 ===
        outName = fullfile(path_out, sprintf('%s_%d_%s_HFBA.mat', ptid, srate, cond));
        save(outName, 'HFBA', '-v7.3');
        fprintf('✅ 已保存: %s\n', outName);
    end
end

fprintf('\n🎯 全部 HFBA 汇总完成\n');