clear all;
clc;
channel_map = containers.Map;
channel_map('PT005') = [23,24,26,27,28,29];
channel_map('PT009') = [72,73,74,80,81];
channel_map('PT011') = [];
channel_map('PT014') = [63, 68, 69];
channel_map('PT015') = [];
channel_map('PT019') = [38,43,44,48];
channel_map('PT028') = [138,139,143,144,146];
channel_map('PT037') = [60,61,62,63];
channel_map('PT043') = [];
channel_map('PT044') = [27, 28, 29,30,31,32,65,67,68];
channel_map('PT046') = [91,92,96];
channel_map('PT051') = [];
channel_map('PT052') = [179, 180, 181, 182,187];
channel_map('PT053') = [56,57,58,59,60,61,62,63,64,65,67,81,82,83];
channel_map('PT054') = [91,92,93,94];
channel_map('PT059') = [70,71,72];
path_1 = 'E:\wdp\pre_process\';
path_2 = 'E:\wdp\TF\slt_filtered_smg\';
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
