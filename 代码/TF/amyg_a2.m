clear; clc;
path_1    = 'E:\wdp\Calligraphy Aesthetics\';
path_2    = 'E:\wdp\TF\slt_filtered_amyg\';
path_3    = 'E:\wdp\TF\epoched_amyg_clean\';
behav_dir = fullfile(path_1, '行为学数据');
if ~exist(path_3, 'dir'); mkdir(path_3); end
srate     = 2000;
base_line = 0.5;
task_t    = 1.5;
base_samp = round(base_line * srate);
task_samp = round(task_t    * srate);
epoch_len = base_samp + task_samp;
event_list = dir(fullfile(path_1, '*_event.mat'));
fprintf('==== 检测到 %d 个事件文件 ====\n', length(event_list));
for event_i = 1:length(event_list)
    event_file_name = event_list(event_i).name;
    [~, name_1, ~]  = fileparts(event_file_name);
    fprintf('\n===== 处理被试 %d: %s =====\n', event_i, name_1);
    event_data = importdata(fullfile(path_1, event_file_name));
    t_list  = event_data(:, 1);
    event_1 = event_data(:, 2);
    nan_mask = isnan(event_1);
    t0 = t_list(nan_mask);
    if isempty(t0)
        warning('⚠️ 未检测到 Stim = NaN 的起始标记，默认使用 t_list(1)');
        t0 = t_list(1);
    end
    valid_mask = ~nan_mask;
    t_list  = t_list(valid_mask);
    event_1 = event_1(valid_mask);
    sub_short = regexprep(name_1, '_event$', '', 'ignorecase');
    sub_short = strrep(sub_short, '_', '');
    fprintf('  → 被试短名: "%s"\n', sub_short);
    behav_pattern = fullfile(behav_dir, sprintf('*%s*_top4_bottom4_mid.mat', sub_short));
    behav_files   = dir(behav_pattern);
    if isempty(behav_files)
        warning('⚠️ 未找到行为学文件: %s', behav_pattern);
        continue;
    end
    behav_file = fullfile(behav_dir, behav_files(1).name);
    fprintf('  → 匹配到行为学文件: %s\n', behav_files(1).name);
    S    = load(behav_file);
    flds = fieldnames(S);
    if ismember('like', flds)
        event_like = S.like(:).';
    elseif ismember('like_colors', flds)
        event_like = S.like_colors(:).';
    else
        warning('⚠️ 行为学文件中未找到 like / like_colors 字段，跳过该被试');
        continue;
    end
    if ismember('dislike', flds)
        event_dislike = S.dislike(:).';
    elseif ismember('dislike_colors', flds)
        event_dislike = S.dislike_colors(:).';
    else
        warning('⚠️ 行为学文件中未找到 dislike / dislike_colors 字段，跳过该被试');
        continue;
    end
    if ismember('neutral', flds)
        event_neutral = S.neutral(:).';
    elseif ismember('neutral_colors', flds)
        event_neutral = S.neutral_colors(:).';
    else
        warning('⚠️ 行为学文件中未找到 neutral / neutral_colors 字段，跳过该被试');
        continue;
    end
    event_like(   event_like   == 0 | isnan(event_like))   = [];
    event_dislike(event_dislike== 0 | isnan(event_dislike))= [];
    event_neutral(event_neutral== 0 | isnan(event_neutral))= [];
    fprintf('  → 行为学数据: like=%d, dislike=%d, neutral=%d\n', ...
        numel(event_like), numel(event_dislike), numel(event_neutral));
    like_ind_1    = find(ismember(event_1, event_like));
    dislike_ind_1 = find(ismember(event_1, event_dislike));
    neu_ind_1     = find(ismember(event_1, event_neutral));
    fprintf('  → 匹配 trial: like=%d, dislike=%d, neutral=%d\n', ...
        length(like_ind_1), length(dislike_ind_1), length(neu_ind_1));
    patt     = fullfile(path_2, sprintf('*%s*_filtered_0.5_195.mat', sub_short));
    eeg_file = dir(patt);
    if isempty(eeg_file)
        fprintf('  ❌ 未找到 0.5–195Hz 宽带滤波文件：%s\n', patt);
        continue;
    end
    eeg_name = eeg_file(1).name;
    fprintf('  → 匹配到宽带文件: %s\n', eeg_name);
    tok = regexp(eeg_name, '(PT\d{3})', 'tokens', 'once');
    if isempty(tok)
        tok = regexp(eeg_name, '(PT\d+)', 'tokens', 'once');
    end
    if isempty(tok)
        warning('⚠️ 无法从文件名中解析 PT 编号，默认使用短名：%s', sub_short);
        subj_pt = sub_short;
    else
        subj_pt = tok{1};
    end
    fprintf('  → 输出用 PT 编号: %s\n', subj_pt);
    eeg_data = importdata(fullfile(path_2, eeg_name));
    [total_len, chann_num] = size(eeg_data);
    fprintf('  → EEG尺寸: %d 点 × %d 通道（宽带）\n', total_len, chann_num);
    T0 = round(t0 * srate);
    seeg_like = nan(epoch_len, chann_num, numel(like_ind_1));
    for k = 1:numel(like_ind_1)
        ts = t_list(like_ind_1(k));
        ts_samp = round(ts * srate);
        a  = 1 + ts_samp - T0 - base_samp;
        b  =      ts_samp - T0 + task_samp;
        if a > 0 && b <= total_len
            epoch = eeg_data(a:b, :);
            base_idx  = 1:base_samp;
            base_mean = mean(epoch(base_idx, :), 1);
            epoch_bs  = epoch - base_mean;
            seeg_like(:, :, k) = epoch_bs;
        else
            fprintf('    ⚠️ like trial %d 超出边界 (a=%d, b=%d)，丢弃\n', k, a, b);
        end
    end
    save(fullfile(path_3, sprintf('%s_%d_like_epoch.mat', subj_pt, srate)), ...
         'seeg_like', '-v7.3');
    fprintf('  ✓ 保存 like epoch（已做基线矫正）\n');
    seeg_dislike = nan(epoch_len, chann_num, numel(dislike_ind_1));
    for k = 1:numel(dislike_ind_1)
        ts = t_list(dislike_ind_1(k));
        ts_samp = round(ts * srate);
        a  = 1 + ts_samp - T0 - base_samp;
        b  =      ts_samp - T0 + task_samp;
        if a > 0 && b <= total_len
            epoch     = eeg_data(a:b, :);
            base_idx  = 1:base_samp;
            base_mean = mean(epoch(base_idx, :), 1);
            epoch_bs  = epoch - base_mean;
            seeg_dislike(:, :, k) = epoch_bs;
        else
            fprintf('    ⚠️ dislike trial %d 超出边界 (a=%d, b=%d)，丢弃\n', k, a, b);
        end
    end
    save(fullfile(path_3, sprintf('%s_%d_dislike_epoch.mat', subj_pt, srate)), ...
         'seeg_dislike', '-v7.3');
    fprintf('  ✓ 保存 dislike epoch（已做基线矫正）\n');
    seeg_neu = nan(epoch_len, chann_num, numel(neu_ind_1));
    for k = 1:numel(neu_ind_1)
        ts = t_list(neu_ind_1(k));
        ts_samp = round(ts * srate);
        a  = 1 + ts_samp - T0 - base_samp;
        b  =      ts_samp - T0 + task_samp;
        if a > 0 && b <= total_len
            epoch     = eeg_data(a:b, :);
            base_idx  = 1:base_samp;
            base_mean = mean(epoch(base_idx, :), 1);
            epoch_bs  = epoch - base_mean;
            seeg_neu(:, :, k) = epoch_bs;
        else
            fprintf('    ⚠️ neutral trial %d 超出边界 (a=%d, b=%d)，丢弃\n', k, a, b);
        end
    end
    save(fullfile(path_3, sprintf('%s_%d_neutral_epoch.mat', subj_pt, srate)), ...
         'seeg_neu', '-v7.3');
    fprintf('  ✓ 保存 neutral epoch（已做基线矫正）\n');
end
fprintf('\n==== 🎉 全部被试分段完成（宽带 epoch 用于 Time-Frequency，含时域基线矫正） ====\n');
