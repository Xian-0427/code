clear; clc;
path_tf    = 'E:\wdp\TF\tf_power_amyg_clean\';
path_out   = 'E:\wdp\TF\tf_results_amyg_clean\';
if ~exist(path_out, 'dir'); mkdir(path_out); end
comparisons = {
    'like',    'dislike';
    'like',    'neutral';
    'dislike', 'neutral'
};
file_list = dir(fullfile(path_tf, '*_like_epoch_clean_TF.mat'));
fprintf('==== 策略 1: 开始处理 %d 个被试 ====\n', length(file_list));
for i = 1:length(file_list)
    token = regexp(file_list(i).name, '^(PT\d+)', 'tokens', 'once');
    if isempty(token), continue; end
    sub_id = token{1};
    fprintf('  Processing %s ...\n', sub_id);
    try
        S_like = load(fullfile(path_tf, sprintf('%s_2000_like_epoch_clean_TF.mat', sub_id)));
        S_dis  = load(fullfile(path_tf, sprintf('%s_2000_dislike_epoch_clean_TF.mat', sub_id)));
        S_neu  = load(fullfile(path_tf, sprintf('%s_2000_neutral_epoch_clean_TF.mat', sub_id)));
        data_map = containers.Map;
        data_map('like')    = S_like.tf_power_avg;
        data_map('dislike') = S_dis.tf_power_avg;
        data_map('neutral') = S_neu.tf_power_avg;
        freqs = S_like.freqs;
        srate = S_like.srate;
    catch
        warning('    数据缺失，跳过被试: %s', sub_id); continue;
    end
    for k = 1:size(comparisons, 1)
        cond_A = comparisons{k, 1};
        cond_B = comparisons{k, 2};
        pow_A = data_map(cond_A);
        pow_B = data_map(cond_B);
        tf_diff = (pow_A - pow_B) ./ (pow_A + pow_B + eps);
        out_name = sprintf('%s_diff_%s_vs_%s.mat', sub_id, cond_A, cond_B);
        save(fullfile(path_out, out_name), 'tf_diff', 'freqs', 'srate', 'cond_A', 'cond_B', '-v7.3');
    end
end
fprintf('\n✅ 策略 1 (两两对比) 执行完毕。\n');
