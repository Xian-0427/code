%% === Step 3: Epoch 分段（最终版：short→PT 映射 + 行为学统一路径） ===
clear; clc;

%% === 路径参数 ===
path_event = 'D:\颜色审美\test1_基于lzx预处理\Calligraphy Aesthetics\';
path_filt  = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\filtered\';
path_epoch = 'D:\颜色审美\test1_基于lzx预处理\Amygdala\epoched_all_trial_qunti_behavior_top3_bottom3\';
path_behav = 'D:\颜色审美\行为学数据群体\';

if ~exist(path_epoch,'dir'); mkdir(path_epoch); end

%% === 参数设置 ===
srate = 2000;
base_line = 0.5;
task_t = 1.5;
band_list = 70:10:150;

%% === short → PT 映射表（根据你提供的16个文件自动生成） ===
short2pt = containers.Map;
short2pt('csy')  = 'PT005';
short2pt('wds')  = 'PT009';
short2pt('lw')   = 'PT011';
short2pt('lqf')  = 'PT014';
short2pt('ljd')  = 'PT015';
short2pt('hy')   = 'PT019';
short2pt('jys')  = 'PT028';
short2pt('slt')  = 'PT037';
short2pt('lyh')  = 'PT043';
short2pt('lqx')  = 'PT044';
short2pt('zyh')  = 'PT046';
short2pt('abdl') = 'PT051';
short2pt('tjm')  = 'PT052';
short2pt('ljx')  = 'PT053';
short2pt('zzh')  = 'PT054';
short2pt('lyl')  = 'PT059';

%% === 获取事件文件列表 ===
event_list = dir(fullfile(path_event, '*_event.mat'));
fprintf('==== 检测到 %d 个事件文件 ====\n', length(event_list));

%% ======================== 主循环 ========================
for ei = 1:length(event_list)

    event_file = event_list(ei).name;
    [~, ev_base, ~] = fileparts(event_file);
    fprintf('\n===== 处理事件文件 %s =====\n', event_file);

    %% 提取短名，例如 csy_event → csy
    tok = regexp(ev_base, '(.+)_event', 'tokens','once');
    short_name = tok{1};

    if ~isKey(short2pt, short_name)
        warning('❌ 未找到短名 "%s" 的 PT 映射，跳过', short_name);
        continue;
    end

    subj_PT = short2pt(short_name);
    fprintf('  → 短名 "%s" 映射为被试编号: %s\n', short_name, subj_PT);

    %% === 载入事件 ===
    E = importdata(fullfile(path_event, event_file));
    t_list = E(:,1);
    trig = E(:,2);

    nan_mask = isnan(trig);
    t0_list = t_list(nan_mask);
    if isempty(t0_list)
        t0 = t_list(1);
    else
        t0 = t0_list(1);
    end
    valid_mask = ~nan_mask;
    t_list = t_list(valid_mask);
    trig   = trig(valid_mask);

    %% === 匹配行为学文件 ===
    %behav_pattern = fullfile(path_behav, sprintf('%s_*typeface_select.mat', subj_PT));  
    
   % B = dir(behav_pattern);

    %if isempty(B)
    %    warning('⚠️ 找不到行为学: %s_*typeface_select.mat', subj_PT);
    %    continue;
    %end

    %behav_file = fullfile(path_behav, B(1).name);
    %fprintf('  → 匹配到行为学文件: %s\n', B(1).name);

    behav_file = fullfile(path_behav, 'typeface_select_top3_bottom3.mat');
if ~exist(behav_file,'file')
    warning('⚠️ 找不到行为学文件: %s', behav_file);
    continue;
end
fprintf('  → 使用统一行为学文件: %s\n', behav_file);

S = load(behav_file);

    %% === 载入行为学 ===
    S = load(behav_file);
    flds = fieldnames(S);

    if ismember('like', flds), event_like = S.like(:).';
    elseif ismember('like_colors', flds), event_like = S.like_colors(:).';
    end

    if ismember('dislike', flds), event_dislike = S.dislike(:).';
    elseif ismember('dislike_colors', flds), event_dislike = S.dislike_colors(:).';
    end

    if ismember('neutral', flds), event_neutral = S.neutral(:).';
    elseif ismember('neutral_colors', flds), event_neutral = S.neutral_colors(:).';
    end

    event_like(event_like==0 | isnan(event_like)) = [];
    event_dislike(event_dislike==0 | isnan(event_dislike)) = [];
    event_neutral(event_neutral==0 | isnan(event_neutral)) = [];

    fprintf('  行为学: like=%d, dislike=%d, neutral=%d\n', ...
            numel(event_like), numel(event_dislike), numel(event_neutral));

    %% 事件匹配
    ind_like = find(ismember(trig, event_like));
    ind_dis  = find(ismember(trig, event_dislike));
    ind_neu  = find(ismember(trig, event_neutral));

    trial_id_like    = ind_like;     % 1×N
    trial_id_dislike = ind_dis;
    trial_id_neutral = ind_neu;

    fprintf('  匹配事件: like=%d, dislike=%d, neutral=%d\n', ...
            length(ind_like), length(ind_dis), length(ind_neu));

    %% ================= 遍历频带 =================
    for bi = 1:length(band_list)-1
        s_band = band_list(bi);
        p_band = band_list(bi+1);

        patt = fullfile(path_filt, sprintf('*%s*_%d_%d.mat', subj_PT, s_band, p_band));
        eeg_files = dir(patt);

        if isempty(eeg_files)
            fprintf('  ❌ 未找到滤波文件（%d-%d Hz）\n', s_band, p_band);
            continue;
        end

        eeg_name = eeg_files(1).name;
        eeg = importdata(fullfile(path_filt, eeg_name));
        [T_all, ch_num] = size(eeg);

        epoch_len = round(srate * (base_line + task_t));
        T0 = round(t0 * srate);

        conds = {'like','dislike','neutral'};
        cond_idx = {ind_like, ind_dis, ind_neu};
        cond_trialid = {trial_id_like, trial_id_dislike, trial_id_neutral};

        for ci = 1:3
            c_name = conds{ci};
            idx    = cond_idx{ci};
            tid    = cond_trialid{ci};

            X = nan(epoch_len, ch_num, numel(idx));

            for k = 1:numel(idx)
                ts = t_list(idx(k));
                a = 1 + round(ts*srate) - T0 - round(base_line*srate);
                b = round(ts*srate) - T0 + round(task_t*srate);

                if a>0 && b<=T_all
                    X(:,:,k) = eeg(a:b,:);
                end
            end

            out_name = sprintf('%s_%d_%s_epoch_%d_%d.mat', ...
                               subj_PT, srate, c_name, s_band, p_band);
            trial_id = tid;  %
            save(fullfile(path_epoch, out_name), 'X','trial_id','-v7.3');
            fprintf('    → 保存 %s (trial_id=%d)\n', out_name, numel(trial_id));
        end
    end
end

fprintf('\n==== 🎉 Step 3 全部完成！ ====\n');