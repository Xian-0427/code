clear; clc;
path_1    = 'E:\wdp\Calligraphy Aesthetics\';
path_2    = 'E:\wdp\TF\slt_filtered_amyg\';
path_3    = 'E:\wdp\GC\amyg_epoch\';
behav_dir = fullfile(path_1, '行为学数据');
if ~exist(path_3, 'dir'); mkdir(path_3); end
srate     = 2000;
base_line = 0.5;
task_t    = 1.5;
bl_pts    = round(base_line * srate);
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
    S = load(behav_file);
    flds = fieldnames(S);
    if ismember('like', flds), event_like = S.like(:).';
    elseif ismember('like_colors', flds), event_like = S.like_colors(:).';
    else, continue; end
    if ismember('dislike', flds), event_dislike = S.dislike(:).';
    elseif ismember('dislike_colors', flds), event_dislike = S.dislike_colors(:).';
    else, continue; end
    if ismember('neutral', flds), event_neutral = S.neutral(:).';
    elseif ismember('neutral_colors', flds), event_neutral = S.neutral_colors(:).';
    else, continue; end
    event_like(event_like==0 | isnan(event_like)) = [];
    event_dislike(event_dislike==0 | isnan(event_dislike)) = [];
    event_neutral(event_neutral==0 | isnan(event_neutral)) = [];
    fprintf('  → 行为学数据: like=%d, dislike=%d, neutral=%d\n', ...
        numel(event_like), numel(event_dislike), numel(event_neutral));
    like_ind    = find(ismember(event_1, event_like));
    dislike_ind = find(ismember(event_1, event_dislike));
    neu_ind     = find(ismember(event_1, event_neutral));
    fprintf('  → 匹配 trial: like=%d, dislike=%d, neutral=%d\n', ...
        length(like_ind), length(dislike_ind), length(neu_ind));
    patt = fullfile(path_2, sprintf('*%s*_filtered_0.5_195.mat', sub_short));
    eeg_file = dir(patt);
    if isempty(eeg_file)
        fprintf('  ❌ 未找到宽带文件！\n');
        continue;
    end
    eeg_name = eeg_file(1).name;
    fprintf('  → 匹配到宽带文件: %s\n', eeg_name);
    tok = regexp(eeg_name, '(PT\d{3})', 'tokens', 'once');
    if isempty(tok), tok = regexp(eeg_name, '(PT\d+)', 'tokens', 'once'); end
    subj_pt = tok{1};
    eeg_data = importdata(fullfile(path_2, eeg_name));
    [total_len, chann_num] = size(eeg_data);
    epoch_len = round(srate * (base_line + task_t));
    T0 = round(t0 * srate);
    seeg_like = nan(epoch_len, chann_num, numel(like_ind));
    for k = 1:numel(like_ind)
        ts = t_list(like_ind(k));
        a  = 1 + round(ts*srate) - T0 - round(base_line*srate);
        b  = round(ts*srate) - T0 + round(task_t*srate);
        if a > 0 && b <= total_len
            seeg_like(:,:,k) = eeg_data(a:b,:);
        end
    end
    if ~isempty(seeg_like)
        bl_mean = squeeze(mean(seeg_like(1:bl_pts,:,:),1));
        seeg_like = seeg_like - reshape(bl_mean,[1,chann_num,numel(like_ind)]);
    end
    save(fullfile(path_3, sprintf('%s_%d_like_epoch.mat', subj_pt, srate)), ...
         'seeg_like', '-v7.3');
    fprintf('  ✓ 保存 like epoch（已 baseline 校正）\n');
    seeg_dislike = nan(epoch_len, chann_num, numel(dislike_ind));
    for k = 1:numel(dislike_ind)
        ts = t_list(dislike_ind(k));
        a  = 1 + round(ts*srate) - T0 - round(base_line*srate);
        b  = round(ts*srate) - T0 + round(task_t*srate);
        if a > 0 && b <= total_len
            seeg_dislike(:,:,k) = eeg_data(a:b,:);
        end
    end
    if ~isempty(seeg_dislike)
        bl_mean = squeeze(mean(seeg_dislike(1:bl_pts,:,:),1));
        seeg_dislike = seeg_dislike - reshape(bl_mean,[1,chann_num,numel(dislike_ind)]);
    end
    save(fullfile(path_3, sprintf('%s_%d_dislike_epoch.mat', subj_pt, srate)), ...
         'seeg_dislike', '-v7.3');
    fprintf('  ✓ 保存 dislike epoch（已 baseline 校正）\n');
    seeg_neu = nan(epoch_len, chann_num, numel(neu_ind));
    for k = 1:numel(neu_ind)
        ts = t_list(neu_ind(k));
        a  = 1 + round(ts*srate) - T0 - round(base_line*srate);
        b  = round(ts*srate) - T0 + round(task_t*srate);
        if a > 0 && b <= total_len
            seeg_neu(:,:,k) = eeg_data(a:b,:);
        end
    end
    if ~isempty(seeg_neu)
        bl_mean = squeeze(mean(seeg_neu(1:bl_pts,:,:),1));
        seeg_neu = seeg_neu - reshape(bl_mean,[1,chann_num,numel(neu_ind)]);
    end
    save(fullfile(path_3, sprintf('%s_%d_neutral_epoch.mat', subj_pt, srate)), ...
         'seeg_neu', '-v7.3');
    fprintf('  ✓ 保存 neutral epoch（已 baseline 校正）\n');
end
fprintf('\n==== 🎉 全部被试分段完成（宽带 epoch + baseline 校正） ====\n');
