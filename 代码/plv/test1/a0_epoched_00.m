%% === Step 3-LF：基于 *_bipolar_hp_notch.mat 的原始分段（用于低频 PLV） ===
clear; clc;

%% === 路径参数 ===
path_event = 'D:\颜色审美\test1_基于lzx预处理\Calligraphy Aesthetics\'; 
path_raw   = 'D:\颜色审美\pre_process\';  % ← 你需要把 *_bipolar_hp_notch.mat 放在这里
path_out   = 'D:\颜色审美\epoched\';    % 输出低频分段
behav_dir  = fullfile(path_event, '行为学数据');

if ~exist(path_out,'dir'), mkdir(path_out); end

%% === 参数设置 ===
fs         = 2000;
base_line  = 0.5;   % baseline -0.5 ~ 0s
task_t     = 1.5;   % 任务期 0~1.5s

%% === 获取 event 文件 ===
event_list = dir(fullfile(path_event, '*_event.mat'));
fprintf('==== 检测到 %d 个事件文件 ====\n', length(event_list));

for ei = 1:length(event_list)

    event_file = event_list(ei).name;
    [~, sub_name] = fileparts(event_file);
    fprintf('\n===== 处理 %s =====\n', sub_name);

    %% === 加载事件 ===
    event_data = importdata(fullfile(path_event, event_file));
    t_list  = event_data(:,1);
    stim_id = event_data(:,2);

    %% === 找 Stim = NaN 的起始时间 ===
    nan_mask = isnan(stim_id);
    t0 = t_list(nan_mask);
    if isempty(t0)
        warning('未检测到 Stim=NaN，默认 t0=t_list(1)');
        t0 = t_list(1);
    end

    t_list  = t_list(~nan_mask);
    stim_id = stim_id(~nan_mask);

    %% === 解析短名 ===
    sub_short = regexprep(sub_name, '_event$', '');
    sub_short = strrep(sub_short, '_', '');
    fprintf('  → 短名: %s\n', sub_short);

    %% === 匹配行为学文件 ===
    patt = fullfile(behav_dir, sprintf('*%s*_top4_bottom4_mid.mat', sub_short));
    behav_file = dir(patt);

    if isempty(behav_file)
        warning('⚠ 未找到行为学文件: %s', patt);
        continue;
    end

    S = load(fullfile(behav_file(1).folder, behav_file(1).name));
    flds = fieldnames(S);

    % like, dislike, neutral
    event_like    = S.like_colors(:).';
    event_dislike = S.dislike_colors(:).';
    event_neutral = S.neutral_colors(:).';

    % 清理
    event_like(event_like==0 | isnan(event_like))         = [];
    event_dislike(event_dislike==0 | isnan(event_dislike)) = [];
    event_neutral(event_neutral==0 | isnan(event_neutral)) = [];

    %% === 匹配 trial =====
    ind_like    = find(ismember(stim_id, event_like));
    ind_dislike = find(ismember(stim_id, event_dislike));
    ind_neutral = find(ismember(stim_id, event_neutral));

    fprintf('  like=%d, neutral=%d, dislike=%d\n', ...
        numel(ind_like), numel(ind_neutral), numel(ind_dislike));

    %% === 找对应 *_bipolar_hp_notch.mat ===
    raw_file = dir(fullfile(path_raw, sprintf('*%s*_bipolar_hp_notch.mat', sub_short)));

    if isempty(raw_file)
        warning('⚠ 没找到原始hp_notch文件: %s', sub_short);
        continue;
    end

    R = load(fullfile(raw_file(1).folder, raw_file(1).name));
    if isfield(R,'seeg_hp_notch')
        data = R.seeg_hp_notch;   % [time × chan]
    else
        fn = fieldnames(R);
        data = R.(fn{1});
    end

    [total_len, ch_num] = size(data);
    fprintf('  → 加载原始数据: [%d × %d]\n', total_len, ch_num);

    epoch_len = round((base_line + task_t) * fs);
    T0 = round(t0 * fs);

    %% === 定义输出 trial 数 ===
    conds = {'like','neutral','dislike'};
    inds  = {ind_like, ind_neutral, ind_dislike};

    for ci = 1:3

        Cname = conds{ci};
        idxs  = inds{ci};

        out = nan(epoch_len, ch_num, numel(idxs));

        for k = 1:numel(idxs)
            ts = t_list(idxs(k));
            a  = 1 + round(ts*fs) - T0 - round(base_line*fs);
            b  = round(ts*fs) - T0 + round(task_t*fs);

            if a>0 && b<=total_len
                out(:,:,k) = data(a:b,:);
            else
                warning('%s trial %d 越界', Cname, k);
            end
        end

        fout = fullfile(path_out, sprintf('%s_%d_%s_epoch_raw.mat', ...
                            sub_short, fs, Cname));
        save(fout, 'out','-v7.3');
        fprintf('  ✔ 保存 %s\n', fout);
    end
end

fprintf('\n🎯 基于 hp_notch 的原始分段全部完成！\n');