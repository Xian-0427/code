%% ==========================================================
%   一键绘制 3 条件 × 2 方向 的 CFC 论文风格图
%   方向1：Amygdala → SMG
%   方向2：SMG → Amygdala
%   低频在 X 轴，高频在 Y 轴
%   自动插值、自动Z分数化、自动保存图片
%   ★ 白色背景版 ★
% ==========================================================
clear; clc;

%% ======== 输入路径（CFC_temp_*.mat 所在目录）========
input_dir = 'D:\颜色审美\PAC';
if ~exist(input_dir, 'dir')
    error('❌ 输入路径不存在: %s', input_dir);
end

%% ======== 输出路径（绘图保存位置）========
save_dir = 'D:\颜色审美\PAC';
if ~exist(save_dir,'dir'), mkdir(save_dir); end

%% ===== 基本参数 =====
conds = {'like','neutral','dislike'};
directions = {'Amyg2SMG','SMG2Amyg'};

%% ===== 高频/低频轴 =====
LF_list  = 1:20;        
HF_edges = 70:10:140;   
HF_list  = HF_edges(1:end-1);   % 70,80,...,130

%% ===== 遍历 三条件 × 两方向 =====
for di = 1:numel(directions)
    direction = directions{di};

    for ci = 1:numel(conds)
        cond = conds{ci};

        %% === 构造输入文件名 ===
        matname = fullfile(input_dir, sprintf('CFC_temp_%s_%s.mat', cond, direction));

        %% === 检查是否存在 ===
        if ~exist(matname,'file')
            warning('⚠ 文件不存在，跳过: %s', matname);
            continue;
        end

        fprintf('📄 加载: %s\n', matname);
        load(matname, 'CFC_group', 'LF_list', 'HF_edges', 'nSub');

        %% === 重新计算 HF_list（防止 mat 里覆盖）===
        HF_list = HF_edges(1:end-1);

        %% === Step 1：Z-normalize ===
        CFC_z = (CFC_group - mean(CFC_group(:))) / std(CFC_group(:));

        %% === Step 2：二维插值（平滑）===
        [Xlf, Yhf] = meshgrid(LF_list, HF_list);
        lf_fine = linspace(min(LF_list), max(LF_list), 200);
        hf_fine = linspace(min(HF_list), max(HF_list), 200);
        [Xq, Yq] = meshgrid(lf_fine, hf_fine);

        CFC_interp = interp2(Xlf, Yhf, CFC_z', Xq, Yq, 'linear');

        %% === Step 3：绘图（白色背景）===
        figure('Position',[200 200 600 500], 'Color','w');
        imagesc(lf_fine, hf_fine, CFC_interp);
        colormap jet;
        colorbar;

        caxis([-2 2]);
set(gca, 'YDir','normal', ...
         'Color','w', ...
         'FontSize', 18);   % ← 调大这里        set(gcf,'InvertHardcopy','off'); % 保存时保持白底
        title(sprintf('%s', cond, nSub), 'FontSize',20);

        %% === Step 4：保存 ===
        savename = fullfile(save_dir, sprintf('%s_%s_CFC_plot.png', direction, cond));
        saveas(gcf, savename);

        fprintf('✔ 保存完成: %s\n', savename);

        close(gcf);
    end
end

fprintf('\n🎉 所有 CFC 图绘制与保存完成！\n');