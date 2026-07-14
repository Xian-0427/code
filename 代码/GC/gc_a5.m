clear; clc;
path_amyg_raw = 'E:\wdp\GC\amyg_epoch\';
path_smg_raw  = 'E:\wdp\GC\smg_epoch\';
path_sig_idx  = 'E:\wdp\GC\responsive_channels_pooled_final\';
path_out      = 'E:\wdp\GC\MVGC_ready_pooled_200Hz_final\';
if ~exist(path_out, 'dir'); mkdir(path_out); end
fs_old = 2000;
fs_new = 200;
conds = {'like', 'neutral', 'dislike'};
files_idx = dir(fullfile(path_sig_idx, '*_HFBA杏仁核_Pooled_Idx.mat'));
ptList = regexp({files_idx.name}, '(PT\d{3,4})', 'match');
if isempty(ptList), error('未找到筛选索引文件'); end
ptList = unique([ptList{:}]);
fprintf('开始组装 %d 名被试数据 (并降采样至 %d Hz)...\n', length(ptList), fs_new);
valid_count = 0;
for pi = 1:length(ptList)
    pt = ptList{pi};
    fprintf('\n>>> 处理被试: %s\n', pt);
    f_idx_A = fullfile(path_sig_idx, sprintf('%s_HFBA杏仁核_Pooled_Idx.mat', pt));
    f_idx_S = fullfile(path_sig_idx, sprintf('%s_HFBA缘上回_Pooled_Idx.mat', pt));
    if ~exist(f_idx_A,'file') || ~exist(f_idx_S,'file'), continue; end
    S1 = load(f_idx_A); idx_A = S1.sig_channels;
    S2 = load(f_idx_S); idx_S = S2.sig_channels;
    if isempty(idx_A) || isempty(idx_S)
        fprintf('   [跳过] 单边缺失\n');
        continue;
    end
    for ci = 1:length(conds)
        cond = conds{ci};
        raw_name = sprintf('%s_%d_%s_epoch.mat', pt, fs_old, cond);
        f_raw_A = fullfile(path_amyg_raw, raw_name);
        f_raw_S = fullfile(path_smg_raw, raw_name);
        if ~exist(f_raw_A,'file') || ~exist(f_raw_S,'file'), continue; end
        D1 = load(f_raw_A); fns1 = fieldnames(D1); raw_A = D1.(fns1{1});
        D2 = load(f_raw_S); fns2 = fieldnames(D2); raw_S = D2.(fns2{1});
        if size(raw_A,3) ~= size(raw_S,3), continue; end
        X_A = raw_A(:, idx_A, :);
        X_S = raw_S(:, idx_S, :);
        fprintf('   [%s] 降采样 %dHz -> %dHz...', cond, fs_old, fs_new);
        [nTime, nChA, nTr] = size(X_A);
        nChS = size(X_S, 2);
        temp = resample(double(X_A(:,1,1)), fs_new, fs_old);
        new_len = length(temp);
        X_A_new = zeros(new_len, nChA, nTr);
        X_S_new = zeros(new_len, nChS, nTr);
        for tr = 1:nTr
            X_A_new(:,:,tr) = resample(double(X_A(:,:,tr)), fs_new, fs_old);
            X_S_new(:,:,tr) = resample(double(X_S(:,:,tr)), fs_new, fs_old);
        end
        combined = cat(2, X_A_new, X_S_new);
        X = permute(combined, [2, 1, 3]);
        ERP = mean(X, 3);
        X = bsxfun(@minus, X, ERP);
        n_amyg = length(idx_A);
        n_smg  = length(idx_S);
        out_name = sprintf('%s_%s_MVGC.mat', pt, cond);
        save(fullfile(path_out, out_name), 'X', 'n_amyg', 'n_smg', '-v7.3');
        fprintf(' 完成。\n');
        valid_count = valid_count + 1;
    end
end
fprintf('\n✅ 组装完成 (200Hz版)，共生成 %d 个文件。\n', valid_count);
