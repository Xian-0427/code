clear all;
clc;
channel_map = containers.Map;
channel_map('PT005') = [44,45,46];
channel_map('PT009') = [16,17,18,19];
channel_map('PT011') = [6,7,8,9,58,59,60,61,62];
channel_map('PT014') = [121,122,123];
channel_map('PT015') = [83,84,85,86];
channel_map('PT019') = [51,52,53,54,139,140,141,142,150,151,152,153];
channel_map('PT028') = [];
channel_map('PT037') = [175, 176,177,178];
channel_map('PT043') = [121, 122,123,218,219];
channel_map('PT044') = [177, 218,219];
channel_map('PT046') = [45,46,47,48,49];
channel_map('PT051') = [117,118,119,120,121];
channel_map('PT052') = [191,192];
channel_map('PT053') = [110,111,129,130];
channel_map('PT054') = [];
channel_map('PT059') = [204,205,206];
path_1 = 'E:\wdp\pre_process\';
path_2 = 'E:\wdp\TF\slt_filtered_amyg\';
if ~exist(path_2, 'dir'); mkdir(path_2); end
srate = 2000;
n_order = 4;
file_list = dir(fullfile(path_1, '*_ref_LN_hp_notch.mat'));
file_list(ismember({file_list.name},{'.','..'})) = [];
fprintf('\n📁 检测到 %d 个文件。\n', length(file_list));
lp_cut = 195;
fn = srate / 2;
Wn = lp_cut / fn;
[bl, al] = butter(n_order, Wn, 'low');
fprintf('  ⚙️ 低通滤波器已设计: 截止频率 %d Hz, 阶数 %d。\n', lp_cut, n_order);
for file_i = 1:length(file_list)
    file_name = file_list(file_i).name;
    [~, name_1, ~] = fileparts(file_name);
    base_name = erase(name_1, '_ref_LN_hp_notch');
    token = regexp(base_name, '^(PT\d+)', 'tokens', 'once');
    if isempty(token)
        warning('⚠️ 跳过（无法识别被试编号）: %s', base_name);
        continue;
    end
    subject_id = token{1};
    if ~isKey(channel_map, subject_id)
        warning('⚠️ channel_map 中无此被试: %s', subject_id);
        continue;
    end
    channels_to_process = channel_map(subject_id);
    if isempty(channels_to_process)
        warning('⚠️ 被试 %s 在 channel_map 中没有定义通道 (为空)，已跳过。', subject_id);
        continue;
    end
    fprintf('\n=== [%d/%d] 处理 %s | 通道数 %d ===\n',...
        file_i, length(file_list), file_name, length(channels_to_process));
    S = load(fullfile(path_1, file_name));
    if isfield(S, 'seeg_hp_notch')
        eeg_data_all = S.seeg_hp_notch;
    else
        fns = fieldnames(S);
        eeg_data_all = S.(fns{1});
    end
    eeg_data = eeg_data_all(:, channels_to_process);
    clear eeg_data_all;
    fprintf('  → 正在应用 195 Hz 低通滤波器 (filtfilt)...\n');
    eeg_bp = filtfilt(bl, al, eeg_data);
    out_name = sprintf('%s_filtered_%0.1f_%d.mat', base_name, 0.5, lp_cut);
    save(fullfile(path_2, out_name), 'eeg_bp', '-v7.3');
    fprintf('  ✓ 已保存：%s\n', out_name);
    clear eeg_bp eeg_data;
end
fprintf('\n🎉 全部文件已低通滤波到 195 Hz。\n');
