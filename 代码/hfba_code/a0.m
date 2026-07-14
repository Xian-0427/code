clear; clc;

% === 1. 路径设置 ===
path_1 = 'D:\颜色审美\PT005_csy\';               % EDF 原始文件路径
path_2 = 'E:\Seeg\pre_process\';      % 输出路径
if ~exist(path_2, 'dir'); mkdir(path_2); end

file_list = dir(fullfile(path_1, '*.edf'));
if isempty(file_list)
    error('未在 %s 下找到任何 .edf 文件。', path_1);
end

fprintf('\n📁 共检测到 %d 个 EDF 文件。\n', length(file_list));

for file_i = 1:length(file_list)
    file_name = file_list(file_i).name;
    [~, name_1, ~] = fileparts(file_name);
    fprintf('\n=== [%d/%d] 处理 %s ===\n', file_i, length(file_list), file_name);

    %% === 2. 读取 EDF ===
    ALL_data = pop_biosig(fullfile(path_1, file_name), 'importevent','off');
    seeg_2d  = double(ALL_data.data');     % [time × chan]
    fs = ALL_data.srate;
    if fs ~= 2000
        fprintf('⚠️ 检测到采样率 %.0f Hz，重采样至 2000 Hz...\n', fs);
        seeg_2d = resample(seeg_2d, 2000, round(fs));
        fs = 2000;
    else
        fprintf('✅ 采样率已为 2000 Hz。\n');
    end

    seeg_chan_struct = ALL_data.chanlocs;
    clear ALL_data;

    seeg_chan = struct2cell(seeg_chan_struct)'; 
    seeg_chan = seeg_chan(:,1);            % 提取通道名列表

    x = size(seeg_2d,1);
    y = size(seeg_2d,2);

    %% === 3. 双极参考 ===
    get_prefix = @(lbl) regexp(lbl,'[A-Za-z]+','match','once');  % 提取字母前缀
    prefix_list = cell(y,1);
    for ci = 1:y
        prefix_list{ci} = get_prefix(seeg_chan{ci});
    end

    seeg_ref_tmp = zeros(x, y-1);
    new_labels   = cell(y-1,1);
    new_idx = 1;

    for ci = 1:(y-1)
        if strcmp(prefix_list{ci}, prefix_list{ci+1})
            seeg_ref_tmp(:, new_idx) = seeg_2d(:, ci) - seeg_2d(:, ci+1);
            new_labels{new_idx} = [seeg_chan{ci} '-' seeg_chan{ci+1}];
            new_idx = new_idx + 1;
        end
    end

    seeg_ref = seeg_ref_tmp(:,1:new_idx-1);
    seeg_chan_bipolar = new_labels(1:new_idx-1);
    clear seeg_ref_tmp new_labels;

    save(fullfile(path_2, [name_1 '_channel_locs_bipolar.mat']), 'seeg_chan_bipolar');
    fprintf('→ 生成 %d 个双极通道。\n', length(seeg_chan_bipolar));

    %% === 4. 单位检测 ===
    max_amp = max(abs(seeg_ref(:)));
    if max_amp > 1e3
        seeg_ref = seeg_ref / 1e6;  % μV → V
        fprintf('⚠️ 检测到振幅较大(%.2f)，执行 μV→V 转换。\n', max_amp);
    else
        fprintf('✅ 振幅正常(最大 %.2f)，无需单位转换。\n', max_amp);
    end

    %% === 5. 高通滤波 (0.5 Hz) ===
    fn = fs/2;
    [b_hp, a_hp] = butter(4, 0.5/fn, 'high');
    seeg_hp = filtfilt(b_hp, a_hp, seeg_ref);
    clear b_hp a_hp;

    %% === 6. 陷波滤波 (50 Hz) ===
    f0 = 50; bw = f0/35;
    d_notch = designfilt('bandstopiir', ...
        'FilterOrder', 2, ...
        'HalfPowerFrequency1', f0 - bw/2, ...
        'HalfPowerFrequency2', f0 + bw/2, ...
        'DesignMethod', 'butter', ...
        'SampleRate', fs);
    seeg_hp_notch = filtfilt(d_notch, seeg_hp);
    clear seeg_hp d_notch;

    % ✅ 仅保存滤波信号，不包含通道名
    save(fullfile(path_2, [name_1 '_ref_LN_hp_notch.mat']), 'seeg_hp_notch', '-v7.3');
    fprintf('✅ 滤波完成并保存（不含通道名）。\n');

    %% === 7. 坏道检测 (基于50Hz能量) ===
    d_peak = designfilt('bandpassiir', ...
        'FilterOrder', 2, ...
        'HalfPowerFrequency1', f0 - bw/2, ...
        'HalfPowerFrequency2', f0 + bw/2, ...
        'DesignMethod', 'butter', ...
        'SampleRate', fs);
    seeg_iir = filtfilt(d_peak, seeg_ref);
    clear d_peak;

    LN = mean(seeg_iir.^2, 1);
    zscore_LN = (LN - median(LN)) / mad(LN,1);
    badChannel = find(zscore_LN > 10);

    if ~isempty(badChannel)
        badChannelNames = seeg_chan_bipolar(badChannel);
        save(fullfile(path_2, [name_1 '_BadChannel.mat']), ...
            'badChannel', 'badChannelNames');
        fprintf('⚠️ 检测到坏道: %s\n', strjoin(badChannelNames, ', '));
    else
        fprintf('✅ 未检测到坏道。\n');
    end

    % 内存清理
    clearvars -except path_1 path_2 file_list file_i;
end

fprintf('\n🎯 所有文件处理完成，共处理 %d 个 EDF 文件。\n', length(file_list));
