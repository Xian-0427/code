clear; clc;
path_in  = 'E:\wdp\perchange\';
path_out = 'E:\wdp\GC\hfba_trial\';
if ~exist(path_out,'dir'); mkdir(path_out); end
srate = 2000;
band_list = 70:10:150;
conds = {'like','neutral','dislike'};
files = dir(fullfile(path_in, sprintf('PT*_%d_*perc.mat', srate)));
allNames = {files.name};
expr = '(PT\d{3,4})';
ptList = unique(regexp(strjoin(allNames), expr, 'match'));
fprintf('共检测到 %d 个被试: %s\n', numel(ptList), strjoin(ptList, ', '));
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
            eeg_data = S.(fn{1});
            fprintf('  [%d-%d Hz] 已加载: %s [%s]\n', ...
                s_band, p_band, eeg_file(1).name, num2str(size(eeg_data)));
            if isempty(all_band_data)
                all_band_data = eeg_data;
            else
                if ~isequal(size(eeg_data), size(all_band_data))
                    warning('⚠️ 尺寸不匹配，跳过该频带');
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
        all_band_data = all_band_data / n_loaded;
        HFBA_trial = all_band_data;
        HFBA_ave = mean(all_band_data, 3, 'omitnan');
        fprintf('  → 平均完成，尺寸 [%s] (跨 %d 个频带)\n', num2str(size(HFBA_ave)), n_loaded);
        outName = fullfile(path_out, sprintf('%s_%d_%s_HFBA.mat', ptid, srate, cond));
        save(outName, 'HFBA_ave', 'HFBA_trial', '-v7.3');
        fprintf('✅ 已保存: %s\n', outName);
    end
end
fprintf('\n🎯 全部 HFBA 汇总完成\n');
