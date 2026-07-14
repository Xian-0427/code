%% =====================================================================
% Step 3 — Fig.4A 风格的三条件 PLV(t) 曲线图
%        输入文件来自 Step2（Morlet 小波版）
%
%        输出：每个被试一张论文风格的图
% =====================================================================

clear; clc;

root_in  = 'D:\颜色审美\PLV\bestChannel_sliding_wavelet\';   % Step2 的输出路径
save_dir = 'D:\颜色审美\PLV\plots_Fig4A\';
if ~exist(save_dir,'dir'), mkdir(save_dir); end

subjects = {'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037','PT043',...
            'PT044','PT046','PT051','PT052','PT053','PT054','PT059'};

conds   = {'like','neutral','dislike'};
colors  = {[0.2 0.4 0.8], [0.4 0.4 0.4], [0.8 0.2 0.2]};  % 蓝 灰 红
labels  = {'喜欢','中性','不喜欢'};    % 中文图例（可改成英文）


%% ======================== 主循环 ========================
for si = 1:numel(subjects)

    sub = subjects{si};
    fprintf('\n绘制被试 %s...\n', sub);

    PLV_t_all = {};
    time_vec = [];

    % -------- 读取三条件数据 --------
    for ci = 1:3
        cond = conds{ci};

        file = fullfile(root_in, sprintf('%s_%s_PLV_wavelet.mat', sub, cond));

        if ~exist(file,'file')
            fprintf('⚠ 缺失 %s-%s，跳过该条件\n', sub, cond);
            PLV_t_all{ci} = [];
            continue;
        end

        S = load(file);
        PLV_t = S.out.PLV_t;
        time_vec = S.out.time;

        PLV_t_all{ci} = PLV_t;
    end

    % -------- 绘图 --------
    figure('Color','w','Position',[200 200 950 420]); hold on;

    for ci = 1:3

        if isempty(PLV_t_all{ci}), continue; end

        plot(time_vec, PLV_t_all{ci}, ...
             'Color', colors{ci}, 'LineWidth', 2.5);

    end

    % ===== 图形修饰（严格对齐论文风格） =====
    xline(0,'--k','LineWidth',1.5);                % 刺激呈现时间线
    xlabel('时间 (s)','FontSize',14);
    ylabel('PLV (1–20 Hz)','FontSize',14);

    title(sprintf('%s — 杏仁核 ↔ 缘上回 连接 (PLV)', sub), ...
          'FontSize',16,'FontWeight','bold');

    legend(labels, 'FontSize',13, 'Location','northwest');

    xlim([-0.5 1.5])
    ylim([0 1])      % PLV 范围通常是 0~1
    grid on

    % 保存
    saveas(gcf, fullfile(save_dir, sprintf('%s_PLV_Fig4A.png', sub)));
    close(gcf)
end

fprintf('\n🎯 Fig.4A 样式图已全部输出至: %s\n', save_dir);