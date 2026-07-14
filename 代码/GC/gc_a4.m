clear; clc;
fs = 2000;
bl = 0.5;
task_t = 1.5;
T_bl   = 1 : round(bl*fs);
T_task = round(bl*fs)+1 : round((bl+task_t)*fs);
conds = {'like','neutral','dislike'};
rois     = {'HFBA杏仁核', 'HFBA缘上回'};
roi_vars = {'HFBA_amyg',  'HFBA_smg'};
n_perm = 1000;
p_alpha = 0.05;
use_best_channel_only = false;
rng(1);
path_in  = 'E:\wdp\GC\hfba_trial_divided\';
path_out = 'E:\wdp\GC\responsive_channels_pooled_final\';
if ~exist(path_out,'dir'); mkdir(path_out); end
files = dir(fullfile(path_in, '*_2000_like_HFBA杏仁核.mat'));
ptList = regexp({files.name}, '(PT\d{3,4})', 'match');
if isempty(ptList)
    error('未找到文件，请检查 path_in 是否正确');
end
ptList = unique([ptList{:}]);
fprintf('检测到 %d 名被试。\n', length(ptList));
for pi = 1:length(ptList)
    pt = ptList{pi};
    fprintf('\n=========== 被试 %s ===========\n', pt);
    for ri = 1:length(rois)
        roi_suffix = rois{ri};
        roi_var    = roi_vars{ri};
        fprintf('  正在处理: %s ...\n', roi_suffix);
        HFBA_all = [];
        valid_conds = 0;
        nTrials_total = 0;
        nT0 = [];
        nC0 = [];
        for ci = 1:length(conds)
            cond = conds{ci};
            fname = sprintf('%s_%d_%s_%s.mat', pt, fs, cond, roi_suffix);
            fpath = fullfile(path_in, fname);
            if ~isfile(fpath)
                continue;
            end
            S = load(fpath);
            if ~isfield(S, roi_var)
                continue;
            end
            data_temp = S.(roi_var);
            if ndims(data_temp) == 2
                data_temp = reshape(data_temp, size(data_temp,1), size(data_temp,2), 1);
            elseif ndims(data_temp) ~= 3
                warning('  [%s-%s] 数据维度异常：%s，跳过该条件', pt, roi_suffix, mat2str(size(data_temp)));
                continue;
            end
            if isempty(nT0)
                nT0 = size(data_temp,1);
                nC0 = size(data_temp,2);
            else
                if size(data_temp,1) ~= nT0 || size(data_temp,2) ~= nC0
                    warning('  [%s-%s-%s] T/C 尺寸不一致，跳过该条件：%s', ...
                        pt, roi_suffix, cond, mat2str(size(data_temp)));
                    continue;
                end
            end
            HFBA_all = cat(3, HFBA_all, data_temp);
            valid_conds = valid_conds + 1;
            nTrials_total = nTrials_total + size(data_temp,3);
        end
        if isempty(HFBA_all)
            fprintf('  -> [跳过] 无可用数据\n');
            continue;
        end
        HFBA_pooled = mean(HFBA_all, 3, 'omitnan');
        [nT, nC] = size(HFBA_pooled);
        if max(T_task) > nT
            warning('  [%s-%s] 时间长度不足（nT=%d），请检查 epoch 是否为 0.5+1.5s（应约4000点）', pt, roi_suffix, nT);
        end
        fprintf('  pooled HFBA: %d 时间点 × %d 通道 | pooled trials=%d | valid conds=%d\n', ...
            nT, nC, nTrials_total, valid_conds);
        pvals   = nan(nC,1);
        masses  = nan(nC,1);
        effects = nan(nC,1);
        for ch = 1:nC
            x = HFBA_pooled(:, ch);
            base = x(T_bl);
            task = x(T_task);
            real_diff = task - mean(base, 'omitnan');
            mu = mean(real_diff, 'omitnan');
            sd = std(real_diff,  'omitnan');
            if ~isfinite(sd) || sd == 0
                sd = 0;
            end
            thresh = mu + sd/2;
            mask = real_diff > thresh;
            if any(mask)
                real_mass = sum(real_diff(mask), 'omitnan');
            else
                real_mass = 0;
            end
            masses(ch) = real_mass;
            sx = std(x, 'omitnan');
            if ~isfinite(sx) || sx == 0
                effects(ch) = 0;
            else
                effects(ch) = abs(mean(task,'omitnan') - mean(base,'omitnan')) / sx;
            end
            concat = [base; task];
            n1 = numel(base);
            null_mass = zeros(n_perm,1);
            for p = 1:n_perm
                idx = randperm(numel(concat));
                b = concat(idx(1:n1));
                t = concat(idx(n1+1:end));
                diff_p = t - mean(b, 'omitnan');
                mu_p = mean(diff_p, 'omitnan');
                sd_p = std(diff_p,  'omitnan');
                if ~isfinite(sd_p) || sd_p == 0
                    sd_p = 0;
                end
                thresh_p = mu_p + sd_p/2;
                mask_p = diff_p > thresh_p;
                if any(mask_p)
                    null_mass(p) = sum(diff_p(mask_p), 'omitnan');
                else
                    null_mass(p) = 0;
                end
            end
            pval = mean(null_mass >= real_mass);
            if pval == 0
                pval = 1/n_perm;
            end
            pvals(ch) = pval;
        end
        rank_table = table((1:nC)', pvals, masses, effects, ...
            'VariableNames', {'chan','p','mass','effect'});
        rank_table = sortrows(rank_table, {'p','mass','effect'}, {'ascend','descend','descend'});
        best_channel = rank_table.chan(1);
        sig_channels_raw = find(pvals < p_alpha).';
        if use_best_channel_only
            sig_channels = best_channel;
        else
            sig_channels = sig_channels_raw;
        end
        fprintf('  -> best_channel = %d | p(best)=%.4g\n', best_channel, pvals(best_channel));
        fprintf('  -> sig_channels_raw (p<%.3f): %d / %d | used sig_channels: %d\n', ...
            p_alpha, numel(sig_channels_raw), nC, numel(sig_channels));
        save_name = sprintf('%s_%s_Pooled_Idx.mat', pt, roi_suffix);
        out_struct = struct();
        out_struct.pt = pt;
        out_struct.roi = roi_suffix;
        out_struct.total_channels = nC;
        out_struct.valid_conds = valid_conds;
        out_struct.pooled_trials = nTrials_total;
        out_struct.n_perm = n_perm;
        out_struct.p_alpha = p_alpha;
        out_struct.use_best_channel_only = use_best_channel_only;
        out_struct.pvals = pvals;
        out_struct.masses = masses;
        out_struct.effects = effects;
        out_struct.best_channel = best_channel;
        out_struct.sig_channels_raw = sig_channels_raw;
        out_struct.sig_channels = sig_channels;
        out_struct.rank_table = rank_table;
        save(fullfile(path_out, save_name), '-struct', 'out_struct');
    end
end
fprintf('\n🎯 Pooled 通道筛选完成！结果保存在: %s\n', path_out);
