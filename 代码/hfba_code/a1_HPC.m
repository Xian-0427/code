%% === a1_filter_bands_fixed.m ===
% 作者: ChatGPT + wjm 2025
% 功能: 从 pre_process2 输出的 *_ref_LN_hp_notch.mat 文件中提取目标通道，
%       并滤波至多个频段保存。
% 修正版: 自动识别被试编号（兼容 PT051_abdl 等命名）

clear all;
clc;

% === 1. 配置通道查找表 ===
channel_map = containers.Map;
channel_map('PT005') = [115,116,117,118,119,129,130,131,132]; 
channel_map('PT009') = [29,30,31]; 
channel_map('PT011') = [16,17,18,19,3,4,5,71,72,73]; 
channel_map('PT014') = [119,120];
channel_map('PT015') = [102,103,104];  %该别试缘上回通道太多了
channel_map('PT019') = [49,50,103,104];
channel_map('PT037') = [140,141,142,174];
channel_map('PT043') = [207,208,209,216,217];
channel_map('PT044') = [170,171];
channel_map('PT046') = [162,163,164,165,166];
channel_map('PT052') = [188,189,190,202,203];
channel_map('PT053') = [99,198,199,200,135,136,137];
channel_map('PT054') = [170,171,172,173];
channel_map('PT059') = [229,230];
% channel_map('PT008') = [...];

% === 2. 路径与参数 ===
path_1 = 'D:\颜色审美\pre_process\';
path_2 = 'D:\颜色审美\test1_基于lzx预处理\HPC\filtered';
if ~exist(path_2, 'dir'); mkdir(path_2); end
srate = 2000;

file_list = dir(fullfile(path_1, '*_bipolar_hp_notch.mat'));
file_list(ismember({file_list.name},{'.','..'})) = [];

l_band = 70;
h_band = 140;
band_width = 10;

fprintf('\n📁 检测到 %d 个文件。\n', length(file_list));

% === 3. 主循环 ===
for file_i = 1:length(file_list)
    file_name = file_list(file_i).name;
    [~, name_1, ~] = fileparts(file_name);
    base_name = erase(name_1, '_bipolar_LN_hp_notch');

    % === 自动提取被试 ID（兼容 PT051_abdl, PT014_lqf 等）===
    tokens = regexp(base_name, '^(PT\d+)', 'tokens', 'once');
    if isempty(tokens)
        warning('⚠️ 无法从 %s 提取被试编号，跳过。', base_name);
        continue;
    end
    subject_id = tokens{1};

    % === 检查是否在映射表中 ===
    if ~isKey(channel_map, subject_id)
        warning('未在 channel_map 中找到被试 ID: %s。跳过文件: %s', subject_id, file_name);
        continue;
    end

    channels_to_process = channel_map(subject_id);
    fprintf('\n=== [%d/%d] 正在处理 %s | ID=%s | 通道数: %d ===\n', ...
        file_i, length(file_list), file_name, subject_id, length(channels_to_process));

    % === 加载数据 ===
    S = load(fullfile(path_1, file_name));
    if isfield(S, 'seeg_hp_notch')
        eeg_data_all = S.seeg_hp_notch;
    else
        fns = fieldnames(S);
        eeg_data_all = S.(fns{1});
    end

    eeg_data = eeg_data_all(:, channels_to_process);  % 提取目标通道
    clear eeg_data_all;

    % === 滤波各频段 ===
    for f_i = l_band:band_width:h_band
        low_cut  = f_i;
        high_cut = f_i + band_width;

        tmp = eegfilt(eeg_data', srate, low_cut, high_cut);  % [chan×time]
        filter_data = tmp';                                 % 转回 [time×chan]

        out_name = sprintf('%s_filtered_%d_%d.mat', base_name, low_cut, high_cut);
        save(fullfile(path_2, out_name), 'filter_data', '-v7.3');

        fprintf('  ✓ 已保存频段 [%d–%d Hz]\n', low_cut, high_cut);
        clear tmp filter_data;
    end

    clear eeg_data;
end

fprintf('\n✅ 全部文件滤波完成（仅保存 filter_data）。\n');
