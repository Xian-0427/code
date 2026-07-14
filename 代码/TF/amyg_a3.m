clear; clc;
path_epoch = 'E:\wdp\TF\epoched_amyg_clean\';
path_tf    = 'E:\wdp\TF\tf_power_amyg_clean\';
if ~exist(path_tf, 'dir'); mkdir(path_tf); end
srate     = 2000;
num_cycles = 7;
freqs = 1:0.5:40;
num_freqs = length(freqs);
file_list = dir(fullfile(path_epoch, '*_epoch_clean.mat'));
fprintf('==== 检测到 %d 个 Epoch 文件，准备开始时频分析 ====\n', length(file_list));
for file_i = 1:length(file_list)
    file_name = file_list(file_i).name;
    [~, name_base, ~] = fileparts(file_name);
    fprintf('\n正在处理: %s ...\n', file_name);
    S = load(fullfile(path_epoch, file_name));
    var_names = fieldnames(S);
    data_3d = S.(var_names{1});
    [n_pnts, n_chans, n_trials] = size(data_3d);
    if n_trials == 0 || isempty(data_3d)
        warning('数据为空，跳过');
        continue;
    end
    tf_power_avg = zeros(num_freqs, n_pnts, n_chans);
    time_wave = -1:1/srate:1;
    wavelets = zeros(num_freqs, length(time_wave));
    for fi = 1:num_freqs
        f = freqs(fi);
        s = num_cycles / (2*pi*f);
        A = 1/sqrt(s*sqrt(pi));
        wavelets(fi,:) = A * exp(2*1i*pi*f*time_wave) .* exp(-time_wave.^2./(2*s^2));
    end
    n_wave = length(time_wave);
    n_conv = n_wave + n_pnts - 1;
    half_wave = floor(n_wave/2);
    wavelets_fft = fft(wavelets, n_conv, 2);
    for chi = 1:n_chans
        chan_data = squeeze(data_3d(:, chi, :));
        sum_power_chan = zeros(num_freqs, n_pnts);
        for tri = 1:n_trials
            signal = chan_data(:, tri)';
            signal_fft = fft(signal, n_conv);
            conv_res_fft = wavelets_fft .* signal_fft;
            conv_res = ifft(conv_res_fft, n_conv, 2);
            conv_res = conv_res(:, half_wave+1 : end-half_wave);
            trial_power = abs(conv_res).^2;
            sum_power_chan = sum_power_chan + trial_power;
        end
        tf_power_avg(:, :, chi) = sum_power_chan / n_trials;
        if mod(chi, 10) == 0
            fprintf('    已完成通道: %d / %d\n', chi, n_chans);
        end
    end
    out_name = fullfile(path_tf, [name_base, '_TF.mat']);
    save(out_name, 'tf_power_avg', 'freqs', 'srate', '-v7.3');
    fprintf('  ✓ 结果已保存: %s\n', out_name);
    clear tf_power_avg data_3d S
end
fprintf('\n🎉 所有文件的时频分析已完成！\n');
