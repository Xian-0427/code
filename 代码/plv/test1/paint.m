%% === 群体三条件 PLV(t) 可视化：杏仁核 ↔ 缘上回 ===
clear; clc;

%% ===== 参数 =====
fs = 2000;
conds = {'like','neutral','dislike'};
colors = {[0.2 0.4 0.8], [0.4 0.4 0.4], [0.8 0.2 0.2]};  % 蓝 灰 红
labels = {'喜欢','中性','不喜欢'};
smooth_window = 100;   % 平滑窗口大小（点）
dpi = 100;

%% ===== 路径 =====
path_plv = 'D:\颜色审美\test1_基于lzx预处理\PLV_Amyg_SMG\';

%% ===== 找所有 PLV 文件 =====
files = dir(fullfile(path_plv, '*_PLV_Amyg_SMG.mat'));
fprintf('检测到 %d 个 PLV 文件。\n', length(files));

%% ===== 根据短名分组 =====
all_subs = {};
for i = 1:length(files)
    fname = files(i).name;
    tok = regexp(fname, '^([a-zA-Z]+)_', 'tokens', 'once');
    if ~isempty(tok)
        all_subs{end+1} = tok{1};
    end
end
subjects = unique(all_subs);
fprintf('有效被试数 = %d\n', length(subjects));

%% =====================================================================
%% =========================== 主循环：三条件 ============================
%% =====================================================================

figure('Color','w','Position',[100 100 900 600]); hold on;

for ci = 1:length(conds)

    cond = conds{ci};
    all_PLV = [];   % [T × subjects]

    fprintf('\n--- 条件: %s ---\n', cond);

    for si = 1:length(subjects)
        sub = subjects{si};

        % 构造文件名
        patt = fullfile(path_plv, sprintf('%s_%s_PLV_Amyg_SMG.mat', sub, cond));
        if ~isfile(patt)
            fprintf('  ⚠ %s 缺失 %s\n', sub, cond);
            continue;
        end

        S = load(patt);
        PLV_t = S.out.PLV_t_mean;   % [T × 1]
        t = S.out.time;

        all_PLV(:, end+1) = PLV_t(:);
    end

    % 若无数据
    if isempty(all_PLV)
        warning('条件 %s 无有效被试数据', cond);
        continue;
    end

    % 均值 + SE
    mean_curve = mean(all_PLV, 2, 'omitnan');
    se_curve   = std(all_PLV, 0, 2, 'omitnan') ./ sqrt(size(all_PLV,2));

    % 平滑
    smooth_mean = smoothdata(mean_curve, 'movmean', smooth_window);
    smooth_se   = smoothdata(se_curve, 'movmean', smooth_window);

    % 阴影
    fill([t' fliplr(t')], ...
         [smooth_mean'+smooth_se' fliplr(smooth_mean'-smooth_se')], ...
         colors{ci}, 'FaceAlpha',0.15, 'EdgeColor','none');

    % 均值曲线
    plot(t, smooth_mean, 'Color', colors{ci}, 'LineWidth', 2.5, ...
         'DisplayName', sprintf('%s (N=%d)', labels{ci}, size(all_PLV,2)));
end

%% ===== 图形设置 =====
xline(0,'--k','刺激开始','LineWidth',1.2,'LabelVerticalAlignment','bottom');

xlabel('时间 (s)');
ylabel('PLV(t)');
title('杏仁核-缘上回  PLV(1~20Hz) 群体平均');

legend('Location','best');
grid on;
set(gca,'FontSize',14);
xlim([-0.5 1.5]);

%% ===== 保存图像 =====
outname = fullfile(path_plv, 'Group_PLV_Amyg_SMG_三条件同图.png');
print(gcf, outname, '-dpng', ['-r' num2str(dpi)]);

fprintf('\n🎯 群体三条件 PLV 图已输出：\n%s\n', outname);