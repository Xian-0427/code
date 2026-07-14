%% === Step L：批量低频滤波（各被试 ROI 自动匹配版） ===
clear; clc;

%% ===== 参数 =====
fs = 2000;
low_freq  = 1;     % 
high_freq = 20;

% 🔹 使用 FIR 而不是 IIR，避免矩阵奇异问题
f_n = [low_freq high_freq] / (fs/2);      % 归一化频率
fir_order = 400;                          % 阶数可以调整（越大越陡）

bp = fir1(fir_order, f_n, 'bandpass');    % 1×(fir_order+1)，没有 a

%% ======== 短名 → PT 编号映射（必填） ========
short2pt = containers.Map;

short2pt('csy') = 'PT005';
short2pt('wds') = 'PT009';
short2pt('lw')  = 'PT011';
short2pt('lqf') = 'PT014';
short2pt('ljd') = 'PT015';
short2pt('hy')  = 'PT019';
short2pt('slt') = 'PT037';
short2pt('lyh') = 'PT043';
short2pt('lqx') = 'PT044';
short2pt('zyh') = 'PT046';
short2pt('abdl')= 'PT051';
short2pt('tjm') = 'PT052';
short2pt('ljx') = 'PT053';
short2pt('lyl') = 'PT059';
short2pt('zzh') = 'PT054';   % 如果存在 zzh

%% ===== 被试 ROI 索引（你已有的 channel_map） =====
channel_map = containers.Map;
channel_map('PT005') = [23,26,27,28]; 
channel_map('PT009') = [72,73,80,81]; 
channel_map('PT014') = [63,68,69];
% channel_map('PT015') = [];  %该别试缘上回通道太多了
channel_map('PT019') = [38];
channel_map('PT028') = [138,139];
channel_map('PT037') = [60,61,62,63];
channel_map('PT044') = [27,31,212,213,214,216];
channel_map('PT046') = [91,92,96];
channel_map('PT052') = [179,180,182];
channel_map('PT053') = [56,57,64,171,172];
channel_map('PT054') = [91,92,93,94];
channel_map('PT059') = [71,72];

%% ===== 路径 =====
path_in  = 'D:\颜色审美\epoched\';
path_out = 'D:\颜色审美\test1_基于lzx预处理\supramarginal\epoched_1~20Hz\';
if ~exist(path_out, 'dir'), mkdir(path_out); end

%% ===== 批处理所有 raw epoch 文件 =====
files = dir(fullfile(path_in,'*epoch_raw.mat'));
fprintf('检测到 %d 个 raw epoch 文件。\n', length(files));


for fi = 1:length(files)

    fname = files(fi).name;
    fprintf('\n=== 处理 %s ===\n', fname);

%% ---- 识别短名（从文件名前缀提取）----
tok = regexp(fname, '^([a-zA-Z]+)', 'tokens', 'once');
if isempty(tok)
    warning('⚠ 未识别到短名，跳过 %s', fname);
    continue;
end
short_name = tok{1};
fprintf('  → 识别短名: %s\n', short_name);

%% ---- 短名 → PT 编号映射 ----
if ~isKey(short2pt, short_name)
    warning('⚠ short2pt 中无 %s 的映射，跳过。', short_name);
    continue;
end
ptid = short2pt(short_name);
fprintf('  → 对应被试: %s\n', ptid);

%% ---- 获取 ROI 通道 ----
if ~isKey(channel_map, ptid)
    warning('⚠ channel_map 未包含 %s，跳过。', ptid);
    continue;
end

roi_channels = channel_map(ptid);
fprintf('  → ROI 通道索引: %s\n', mat2str(roi_channels));
    %% ---- 获取被试 ROI 通道 ----
    if ~isKey(channel_map, ptid)
        warning('⚠ channel_map 中无 %s，跳过。', ptid);
        continue;
    end

    roi_channels = channel_map(ptid);
    fprintf('  → ROI 通道索引: %s\n', mat2str(roi_channels));

    %% ---- 加载原始 epoch 数据 ----
    S = load(fullfile(path_in, fname));
    fn = fieldnames(S);
    data = S.(fn{1});      % [T × C × Trials]

    [T, C, N] = size(data);
    fprintf('  → 尺寸: %d × %d × %d\n', T, C, N);

    %% ---- 提取 ROI 通道 ----
    data_roi = data(:, roi_channels, :);
    roi_num = length(roi_channels);

    %% ---- 滤波分配 ----
    data_lf = zeros(size(data_roi));

    %% ---- trial × 通道 双向 IIR 滤波 ----
    for ch = 1:roi_num
        for tr = 1:N
            x = double(data_roi(:, ch, tr));             % 确保是 double
            data_lf(:, ch, tr) = filtfilt(bp, 1, x);     % FIR: a=1
        end
    end

    %% ---- 输出文件名 ----
    outname = strrep(fname, '_epoch_raw', '_epoch_lf');
    outpath = fullfile(path_out, outname);

    save(outpath, 'data_lf', 'fs', 'roi_channels', ...
         'low_freq', 'high_freq', '-v7.3');

    fprintf('  ✔ 保存低频数据至 %s\n', outpath);

end

fprintf('\n🎯 低频滤波（自动 ROI）全部完成！\n');