clear; clc; close all;
delete(gcp('nocreate'));
parpool('local12', 11);
path_in  = 'E:\wdp\GC\MVGC_ready_pooled_200Hz_final\';
path_out = 'E:\wdp\GC\Results_GroupPerm_99p9CI_200Hz_test_bs10_ac300_2_bs12_new\';
if ~exist(path_out,'dir'); mkdir(path_out); end
conds = {'like','neutral','dislike'};
srate = 200;
f_res = 512;
max_plot_freq = 30;
alpha = 0.001;
n_perm = 1000;
acmaxlags = 300;
regmode   = 'LWR';
icregmode = 'LWR';
momin = 6;
momax = 10;
block_size = 12;
baseline_sec = 0.5;
baseline_samples = round(baseline_sec * srate);
rng(1);
min_f_res = acmaxlags + 1;
if f_res < min_f_res
    f_res_new = 2^nextpow2(min_f_res);
    fprintf('[INFO] f_res=%d < acmaxlags+1=%d, 自动提升到 %d（避免 FFT truncate）\n', ...
        f_res, min_f_res, f_res_new);
    f_res = f_res_new;
end
freqs_all  = linspace(0, srate/2, f_res+1);
plot_idx   = freqs_all <= max_plot_freq;
freqs_plot = freqs_all(plot_idx);
nF = numel(freqs_plot);
Group = struct();
Group.meta.srate = srate;
Group.meta.f_res = f_res;
Group.meta.max_plot_freq = max_plot_freq;
Group.meta.alpha = alpha;
Group.meta.n_perm = n_perm;
Group.meta.acmaxlags = acmaxlags;
Group.meta.block_size = block_size;
Group.meta.momin = momin;
Group.meta.momax = momax;
Group.meta.regmode = regmode;
Group.meta.icregmode = icregmode;
Group.meta.baseline_sec = baseline_sec;
for c = 1:numel(conds)
    cond = conds{c};
    fprintf('\n==============================\n');
    fprintf('Condition: %s\n', cond);
    fprintf('==============================\n');
    files = dir(fullfile(path_in, sprintf('PT*_%s_MVGC.mat', cond)));
    if isempty(files)
        warning('未找到 %s 条件文件，跳过。', cond);
        continue;
    end
    nSub = numel(files);
    fprintf('发现文件数（被试数）= %d\n', nSub);
    hLoad = waitbar(0, sprintf('[%s] Loading subjects...', cond), 'Name', 'Step6 Progress');
    cleanupLoad = onCleanup(@() safe_close_waitbar(hLoad));
    Xcell = cell(nSub,1);
    nAm   = zeros(nSub,1);
    nSm   = zeros(nSub,1);
    subID = cell(nSub,1);
    for s = 1:nSub
        fname = files(s).name;
        tok = regexp(fname, '^(PT\d+)_', 'tokens', 'once');
        if ~isempty(tok), subID{s} = tok{1}; else, subID{s} = fname; end
        S = load(fullfile(path_in, fname), 'X','n_amyg','n_smg');
        X = double(S.X);
        n_amyg = S.n_amyg;
        n_smg  = S.n_smg;
        if size(X,2) > baseline_samples
            X = X(:, baseline_samples+1:end, :);
        end
        ERP = mean(X, 3);
        X = bsxfun(@minus, X, ERP);
        Xcell{s} = X;
        nAm(s) = n_amyg;
        nSm(s) = n_smg;
        waitbar(s/nSub, hLoad, sprintf('[%s] Loading: %d/%d (%s)', cond, s, nSub, subID{s}));
    end
    safe_close_waitbar(hLoad);
    GC_A2S_sub = nan(nSub, nF);
    GC_S2A_sub = nan(nSub, nF);
    morder_vec = nan(nSub, 1);
    hReal = waitbar(0, sprintf('[%s] Computing REAL GC...', cond), 'Name', 'Step6 Progress');
    cleanupReal = onCleanup(@() safe_close_waitbar(hReal));
    for s = 1:nSub
        X = Xcell{s};
        n_amyg = nAm(s);
        n_smg  = nSm(s);
        [gcA2S, gcS2A, morder] = compute_spgc_one_subject( ...
            X, n_amyg, n_smg, regmode, icregmode, momin, momax, acmaxlags, f_res, plot_idx);
        GC_A2S_sub(s,:) = gcA2S;
        GC_S2A_sub(s,:) = gcS2A;
        morder_vec(s)   = morder;
        waitbar(s/nSub, hReal, sprintf('[%s] REAL GC: %d/%d (%s)', cond, s, nSub, subID{s}));
    end
    safe_close_waitbar(hReal);
    GC_A2S_mean = mean(GC_A2S_sub, 1, 'omitnan');
    GC_S2A_mean = mean(GC_S2A_sub, 1, 'omitnan');
    fprintf('开始组水平 permutation（%d 次, alpha=%.4f, block=%d, ROI-independent）...\n', ...
        n_perm, alpha, block_size);
    Perm_A2S = nan(n_perm, nF);
    Perm_S2A = nan(n_perm, nF);
    dq = parallel.pool.DataQueue;
    hPerm = waitbar(0, sprintf('[%s] Permutation: 0/%d', cond, n_perm), 'Name', 'Step6 Progress');
    cleanupPerm = onCleanup(@() safe_close_waitbar(hPerm));
    update_waitbar(struct('cmd','init','h',hPerm,'N',n_perm,'cond',cond));
    afterEach(dq, @update_waitbar);
    parfor p = 1:n_perm
        rng(10000 + p);
        tmpA = nan(nSub, nF);
        tmpS = nan(nSub, nF);
        for s = 1:nSub
            X = Xcell{s};
            n_amyg = nAm(s);
            n_smg  = nSm(s);
            amyg_idx = 1:n_amyg;
            smg_idx  = (n_amyg+1):(n_amyg+n_smg);
            Xp = X;
            Xp(amyg_idx,:,:) = block_shuffle_trials_multivar(X(amyg_idx,:,:), block_size);
            Xp(smg_idx,:,:)  = block_shuffle_trials_multivar(X(smg_idx,:,:),  block_size);
            morder = morder_vec(s);
            if isnan(morder) || morder < momin || morder > momax
                morder = 8;
            end
            [gcA2S_p, gcS2A_p] = compute_spgc_fixed_order( ...
                Xp, n_amyg, n_smg, regmode, acmaxlags, f_res, plot_idx, morder);
            tmpA(s,:) = gcA2S_p;
            tmpS(s,:) = gcS2A_p;
        end
        Perm_A2S(p,:) = mean(tmpA, 1, 'omitnan');
        Perm_S2A(p,:) = mean(tmpS, 1, 'omitnan');
        send(dq, struct('cmd','tick'));
    end
    update_waitbar(struct('cmd','close'));
    safe_close_waitbar(hPerm);
    Thr_A2S = quantile(Perm_A2S, 1-alpha, 1);
    Thr_S2A = quantile(Perm_S2A, 1-alpha, 1);
    Group.(cond).subID = subID;
    Group.(cond).freq  = freqs_plot;
    Group.(cond).A2S_sub  = GC_A2S_sub;
    Group.(cond).S2A_sub  = GC_S2A_sub;
    Group.(cond).A2S_mean = GC_A2S_mean;
    Group.(cond).S2A_mean = GC_S2A_mean;
    Group.(cond).morder   = morder_vec;
    Group.(cond).perm.A2S = Perm_A2S;
    Group.(cond).perm.S2A = Perm_S2A;
    Group.(cond).thr.A2S  = Thr_A2S;
    Group.(cond).thr.S2A  = Thr_S2A;
    fig = figure('Color','w','Position',[200 200 900 380]);
    subplot(1,2,1);
    plot(freqs_plot, GC_A2S_mean, 'LineWidth', 2); hold on;
    plot(freqs_plot, Thr_A2S, '--', 'LineWidth', 2);
    xlabel('Frequency (Hz)'); ylabel('Spectral GC');
    title(sprintf('%s: Amyg \\rightarrow SMG (Group Mean)', cond), 'Interpreter','none');
    xlim([0 max_plot_freq]); grid on;
    legend({'Real (grand avg)', sprintf('%.1f%% CI (perm)', 100*(1-alpha))}, 'Location','best');
    subplot(1,2,2);
    plot(freqs_plot, GC_S2A_mean, 'LineWidth', 2); hold on;
    plot(freqs_plot, Thr_S2A, '--', 'LineWidth', 2);
    xlabel('Frequency (Hz)'); ylabel('Spectral GC');
    title(sprintf('%s: SMG \\rightarrow Amyg (Group Mean)', cond), 'Interpreter','none');
    xlim([0 max_plot_freq]); grid on;
    legend({'Real (grand avg)', sprintf('%.1f%% CI (perm)', 100*(1-alpha))}, 'Location','best');
    saveas(fig, fullfile(path_out, sprintf('GC_Group_%s.png', cond)));
    close(fig);
    fprintf('✅ %s 完成：已保存组结果与图片。\n', cond);
end
save(fullfile(path_out, 'GC_Group_Results_200Hz.mat'), 'Group', '-v7.3');
fprintf('\n🎉 Step6 完成：已保存 %s\n', fullfile(path_out, 'GC_Group_Results_200Hz.mat'));
function [gcA2S, gcS2A, morder] = compute_spgc_one_subject( ...
    X, n_amyg, n_smg, regmode, icregmode, momin, momax, acmaxlags, f_res, plot_idx)
    nvar = size(X,1);
    if n_amyg + n_smg ~= nvar
        error('n_amyg + n_smg 与 X 通道数不一致。');
    end
    try
        evalc('[aic, ~] = tsdata_to_infocrit(X, momax, icregmode);');
        aic_sel = aic(momin:momax);
        [~, k] = min(aic_sel);
        morder = momin + k - 1;
    catch
        morder = 8;
    end
    [gcA2S, gcS2A] = compute_spgc_fixed_order(X, n_amyg, n_smg, regmode, acmaxlags, f_res, plot_idx, morder);
end
function [gcA2S, gcS2A] = compute_spgc_fixed_order( ...
    X, n_amyg, n_smg, regmode, acmaxlags, f_res, plot_idx, morder)
    nvar = size(X,1);
    amyg_idx = 1:n_amyg;
    smg_idx  = (n_amyg+1):(n_amyg+n_smg);
    try
        [A, SIG] = tsdata_to_var(X, morder, regmode);
    catch
        [A, SIG] = tsdata_to_var(X, morder, 'OLS');
    end
    [G, info] = var_to_autocov(A, SIG, acmaxlags);
    hasError = false;
    if isstruct(info)
        if isfield(info,'error') && info.error ~= 0
            hasError = true;
        end
    elseif isnumeric(info)
        if info ~= 0
            hasError = true;
        end
    end
    if hasError
        gcA2S = nan(1, sum(plot_idx));
        gcS2A = nan(1, sum(plot_idx));
        return;
    end
    f = autocov_to_spwcgc(G, f_res);
    f(f < 0) = 0;
    A2S = squeeze(mean(mean(f(smg_idx, amyg_idx, :), 1), 2));
    S2A = squeeze(mean(mean(f(amyg_idx, smg_idx, :), 1), 2));
    A2S = A2S(:).';
    S2A = S2A(:).';
    gcA2S = A2S(plot_idx);
    gcS2A = S2A(plot_idx);
end
function Xp = block_shuffle_trials_multivar(X, block_size)
    [nvar, T, ntr] = size(X);
    Xp = zeros(nvar, T, ntr);
    n_blocks = floor(T / block_size);
    rem_len  = T - n_blocks * block_size;
    if n_blocks <= 1
        Xp = X;
        return;
    end
    for tr = 1:ntr
        perm_idx = randperm(n_blocks);
        core_idx = 1:(n_blocks*block_size);
        core = X(:, core_idx, tr);
        core_blocks = reshape(core, nvar, block_size, n_blocks);
        core_blocks = core_blocks(:,:,perm_idx);
        core_new = reshape(core_blocks, nvar, n_blocks*block_size);
        if rem_len > 0
            tail = X(:, core_idx(end)+1:end, tr);
            Xp(:,:,tr) = [core_new, tail];
        else
            Xp(:,:,tr) = core_new;
        end
    end
end
function update_waitbar(msg)
    persistent h N cnt condName t0
    if isstruct(msg) && isfield(msg,'cmd')
        switch msg.cmd
            case 'init'
                h = msg.h;
                N = msg.N;
                cnt = 0;
                condName = msg.cond;
                t0 = tic;
            case 'tick'
                cnt = cnt + 1;
                if isempty(h) || ~isvalid(h); return; end
                frac = cnt / N;
                elapsed = toc(t0);
                if frac > 0
                    eta = elapsed * (1-frac) / frac;
                else
                    eta = NaN;
                end
                if isnan(eta)
                    txt = sprintf('[%s] Permutation: %d/%d', condName, cnt, N);
                else
                    txt = sprintf('[%s] Permutation: %d/%d | ETA %.1fs', condName, cnt, N, eta);
                end
                waitbar(frac, h, txt);
            case 'close'
                h = [];
                N = [];
                cnt = [];
                condName = [];
                t0 = [];
        end
    end
end
function safe_close_waitbar(h)
    if ~isempty(h) && isvalid(h)
        close(h);
    end
end
