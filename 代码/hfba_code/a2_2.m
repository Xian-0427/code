%% === Step 3: Epoch 分段（自动匹配 + 保存名仅用PT编号） ===
clear; clc;

%% === 路径参数 ===
path_1    = 'D:\颜色审美\test1_基于lzx预处理\Calligraphy Aesthetics\';   % *_event.mat
path_2    = 'D:\颜色审美\test1_基于lzx预处理\PCU\filtered\';            % 滤波后文件
path_3    = 'D:\颜色审美\test1_基于lzx预处理\PCU\epoched_top4_mid_bottom4\';                 % 分段输出路径
behav_dir = fullfile(path_1, '行为学数据');       % 行为学
if ~exist(path_3, 'dir'); mkdir(path_3); end

%% === 参数设置 ===
srate     = 2000;             % Hz（后续命名用）
base_line = 0.5;              % s
task_t    = 1.5;              % s
band_list = 70:10:150;        % 70–80, 80–90, ..., 140–150

%% === 获取事件文件列表 ===
event_list = dir(fullfile(path_1, '*_event.mat'));
fprintf('==== 检测到 %d 个事件文件 ====\n', length(event_list));

for event_i = 1:length(event_list)
    event_file_name = event_list(event_i).name;
    [~, name_1, ~]  = fileparts(event_file_name);
    fprintf('\n===== 处理被试 %d: %s =====\n', event_i, name_1);

    %% 载入事件
    event_data = importdata(fullfile(path_1, event_file_name));
    t_list  = event_data(:, 1);
    event_1 = event_data(:, 2);

    %% Stim=NaN 行作时间零点 t0
    nan_mask = isnan(event_1);
    t0 = t_list(nan_mask);
    if isempty(t0)
        warning('⚠️ 未检测到 Stim = NaN 的起始标记，默认使用 t_list(1)');
        t0 = t_list(1);
    end
    valid_mask = ~nan_mask;
    t_list  = t_list(valid_mask);
    event_1 = event_1(valid_mask);

    %% 提取短名（abdl, csy 等）
    sub_short = regexprep(name_1, '_event$', '', 'ignorecase');
    sub_short = strrep(sub_short, '_', '');
    fprintf('  → 被试短名: "%s"\n', sub_short);

    %% 匹配行为学
    behav_pattern = fullfile(behav_dir, sprintf('*%s*_top4_bottom4_mid.mat', sub_short));
    behav_files   = dir(behav_pattern);
    if isempty(behav_files)
        warning('⚠️ 未找到行为学文件（模式: %s）', behav_pattern);
        continue;
    end
    behav_file = fullfile(behav_dir, behav_files(1).name);
    fprintf('  → 匹配到行为学文件: %s\n', behav_files(1).name);

    %% 从行为学文件名提取全名（可能是 abdl 或 PT051_abdl；仅用于匹配，不用于保存）
    behav_base = regexprep(behav_files(1).name, '_top4_bottom4_mid.mat', '');
    fprintf('  → 行为学 ID(用于匹配): "%s"\n', behav_base);

    %% 载入行为学数据（兼容 *_colors）
    S = load(behav_file);
    flds = fieldnames(S);

    if ismember('like', flds),        event_like = S.like(:).';
    elseif ismember('like_colors', flds),    event_like = S.like_colors(:).';
    else, warning('⚠️ 未检测到 like / like_colors'); continue; 
    end

    if ismember('dislike', flds),     event_dislike = S.dislike(:).';
    elseif ismember('dislike_colors', flds), event_dislike = S.dislike_colors(:).';
    else, warning('⚠️ 未检测到 dislike / dislike_colors'); continue; 
    end

    if ismember('neutral', flds),     event_neutral = S.neutral(:).';
    elseif ismember('neutral_colors', flds), event_neutral = S.neutral_colors(:).';
    else, warning('⚠️ 未检测到 neutral / neutral_colors'); continue; 
    end

    % 清洗
    event_like(event_like==0 | isnan(event_like))       = [];
    event_dislike(event_dislike==0 | isnan(event_dislike)) = [];
    event_neutral(event_neutral==0 | isnan(event_neutral)) = [];

    fprintf('  → 行为学数据: like=%d, dislike=%d, neutral=%d\n', ...
        numel(event_like), numel(event_dislike), numel(event_neutral));

    %% 匹配刺激编号到事件
    like_ind_1    = find(ismember(event_1, event_like));
    dislike_ind_1 = find(ismember(event_1, event_dislike));
    neu_ind_1     = find(ismember(event_1, event_neutral));
    fprintf('  → 行为学匹配: like=%d, dislike=%d, neutral=%d\n', ...
        length(like_ind_1), length(dislike_ind_1), length(neu_ind_1));

     %% 直接用行号生成唯一 trial_id
    trial_id_like     = like_ind_1(:)';    
    trial_id_dislike  = dislike_ind_1(:)';
    trial_id_neutral  = neu_ind_1(:)';

    %% 遍历频带
    for bi = 1:length(band_list)-1
        s_band = band_list(bi);
        p_band = band_list(bi+1);

        % 在滤波目录中根据“短名/行为学名”宽松匹配
        % 目标例子：PT051_abdl_filtered_70_80.mat
        % 优先用包含短名的模式匹配
        patt1 = fullfile(path_2, sprintf('*%s*_filtered_%d_%d.mat', sub_short, s_band, p_band));
        patt2 = fullfile(path_2, sprintf('*%s*_filtered_%d_%d.mat', behav_base, s_band, p_band));
        patt3 = fullfile(path_2, sprintf('*%s*_%d_%d.mat', sub_short, s_band, p_band));   % 兜底
        patt4 = fullfile(path_2, sprintf('*%s*_%d_%d.mat', behav_base, s_band, p_band));  % 兜底

        eeg_file = [dir(patt1); dir(patt2)];
        if isempty(eeg_file), eeg_file = [dir(patt3); dir(patt4)]; end

        fprintf('  [DEBUG] 搜索1: %s\n', patt1);
        fprintf('  [DEBUG] 搜索2: %s\n', patt2);
        if isempty(eeg_file)
            fprintf('  [DEBUG] 搜索3: %s\n', patt3);
            fprintf('  [DEBUG] 搜索4: %s\n', patt4);
        end

        if isempty(eeg_file)
            fprintf('  ❌ 未匹配到滤波文件（%d-%d Hz）。\n', s_band, p_band);
            continue;
        end

        % 取第一个匹配文件
        eeg_name = eeg_file(1).name;
        fprintf('  ✅ 匹配到滤波文件: %s\n', eeg_name);

        % 从滤波文件名中提取 PT 编号（例如 PT005_abdl_filtered_70_80 → PT005）
        [~, eeg_base, ~] = fileparts(eeg_name);
        % 优先匹配 PT后接3位数字；若失败，再放宽（PT后接1-4位）
        tok = regexp(eeg_base, '(PT\d{3})', 'tokens', 'once');
        if isempty(tok)
            tok = regexp(eeg_base, '(PT\d{1,4})', 'tokens', 'once');
        end
        if isempty(tok)
            warning('⚠️ 无法从文件名中提取 PT 编号，使用短名替代。'); 
            subj_pt = upper(sub_short); % 备选
        else
            subj_pt = tok{1};
        end
        fprintf('  → 输出用 PT 编号: %s\n', subj_pt);

        % 载入 EEG 数据
        eeg_data = importdata(fullfile(path_2, eeg_name)); % [time × chan]
        [total_len, chann_num] = size(eeg_data);
        fprintf('  → EEG尺寸: %d 点 × %d 通道 | 频带[%d-%d]\n', ...
            total_len, chann_num, s_band, p_band);

        epoch_len = round(srate * (base_line + task_t));
        T0 = round(t0 * srate);

        % LIKE
        seeg_like = nan(epoch_len, chann_num, numel(like_ind_1));
        for k = 1:numel(like_ind_1)
            ts     = t_list(like_ind_1(k));
            a      = 1 + round(ts * srate) - T0 - round(base_line*srate);
            b      = round(ts * srate) - T0 + round(task_t*srate);
            if a > 0 && b <= total_len
                seeg_like(:,:,k) = eeg_data(a:b, :);
            else
                warning('like trial %d 越界 (a=%d, b=%d, n=%d)', k, a, b, total_len);
            end
        end
        out_like = fullfile(path_3, sprintf('%s_%d_like_epoch_%d_%d.mat', ...
                            subj_pt, srate, s_band, p_band));
        save(out_like, 'seeg_like', 'trial_id_like','-v7.3');
        fprintf('  ✅ 保存: %s\n', out_like);

        % DISLIKE
        seeg_dislike = nan(epoch_len, chann_num, numel(dislike_ind_1));
        for k = 1:numel(dislike_ind_1)
            ts     = t_list(dislike_ind_1(k));
            a      = 1 + round(ts * srate) - T0 - round(base_line*srate);
            b      = round(ts * srate) - T0 + round(task_t*srate);
            if a > 0 && b <= total_len
                seeg_dislike(:,:,k) = eeg_data(a:b, :);
            else
                warning('dislike trial %d 越界 (a=%d, b=%d, n=%d)', k, a, b, total_len);
            end
        end
        out_dis = fullfile(path_3, sprintf('%s_%d_dislike_epoch_%d_%d.mat', ...
                            subj_pt, srate, s_band, p_band));
        save(out_dis,'seeg_dislike', 'trial_id_dislike', '-v7.3');
        fprintf('  ✅ 保存: %s\n', out_dis);

        % NEUTRAL
        seeg_neu = nan(epoch_len, chann_num, numel(neu_ind_1));
        for k = 1:numel(neu_ind_1)
            ts     = t_list(neu_ind_1(k));
            a      = 1 + round(ts * srate) - T0 - round(base_line*srate);
            b      = round(ts * srate) - T0 + round(task_t*srate);
            if a > 0 && b <= total_len
                seeg_neu(:,:,k) = eeg_data(a:b, :);
            else
                warning('neutral trial %d 越界 (a=%d, b=%d, n=%d)', k, a, b, total_len);
            end
        end
        out_neu = fullfile(path_3, sprintf('%s_%d_neutral_epoch_%d_%d.mat', ...
                            subj_pt, srate, s_band, p_band));
        save(out_neu,'seeg_neu', 'trial_id_neutral', '-v7.3');
        fprintf('  ✅ 保存: %s\n', out_neu);
    end
end

fprintf('\n==== ✅ 全部被试分段完成（输出命名仅用 PT 编号） ====\n');
