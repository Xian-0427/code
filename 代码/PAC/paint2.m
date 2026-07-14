%% ==========================================================
%   PAC 2D 可视化（论文 Fig.4 风格）
%   - 低频相位 LF (Hz) → X 轴
%   - 高频振幅 HF (Hz) → Y 轴
%   - PACz → 颜色
%   - 自动插值、自动美化、自动保存
% ==========================================================
clear; clc;

%% ======== 输入路径（放 CFC_temp_*.mat 的目录）========
input_dir = 'D:\颜色审美\PAC\test2';   % ←← 你的 Step2 输出路径
if ~exist(input_dir, 'dir')
    error('❌ 输入路径不存在: %s', input_dir);
end

%% ======== 输出路径（图像保存）========
save_dir = 'D:\颜色审美\PAC';
if ~exist(save_dir,'dir'), mkdir(save_dir); end

%% ===== 基本参数 =====
conds = {'like','neutral','dislike'};
directions = {'Amyg2SMG','SMG2Amyg'};

%% ======= 遍历 三条件 × 两方向 =======
for di = 1:numel(directions)
    direction = directions{di};

    for ci = 1:numel(conds)
        cond = conds{ci};

        %% === 1. 加载数据 ===
        file_in = fullfile(input_dir, sprintf('CFC_temp_%s_%s.mat', cond, direction));

        if ~exist(file_in,'file')
            warning('⚠ 文件不存在，跳过: %s', file_in);
            continue;
        end

        fprintf('📄 加载: %s\n', file_in);
        load(file_in, 'CFC_group', 'LF_list', 'HF_edges');

        %% === 2. 高频中心频率数组 ===
        HF_centers = (HF_edges(1:end-1) + HF_edges(2:end)) / 2;

        % CFC_group 的维度必须是 (LF × HF)
        [nLF, nHF] = size(CFC_group);
        HF_centers = HF_centers(1:nHF);   % 自动匹配实际高频数量

        %% === 3. 二维插值（高分辨率图） ===
        [Xlf, Yhf] = meshgrid(LF_list, HF_centers);

        lf_fine = linspace(min(LF_list), max(LF_list), 300);
        hf_fine = linspace(min(HF_centers), max(HF_centers), 300);
        [Xq, Yq] = meshgrid(lf_fine, hf_fine);

        % ★★ CFC_group 必须转置才能与 meshgrid 对齐
        CFC_interp = interp2(Xlf, Yhf, CFC_group', Xq, Yq, 'linear');

        %% === 4. 绘图（论文风格） ===
        figure('Position',[200 200 650 520]);
        imagesc(lf_fine, hf_fine, CFC_interp);
        set(gca,'YDir','normal');
        colormap jet;

        caxis([-3 3]);            % PACz 标准范围
        colorbar;

        xlabel('低频相位 LF (Hz)', 'FontSize', 13);
        ylabel('高频振幅 HF (Hz)', 'FontSize', 13);
        title(sprintf('%s  →  %s', direction, cond), 'FontSize', 15, 'FontWeight','bold');

        %% === 5. 保存图像 ===
        save_name = sprintf('PAC2D_%s_%s.png', direction, cond);
        saveas(gcf, fullfile(save_dir, save_name));

        fprintf('✔ 已保存: %s\n', save_name);
    end
end

fprintf('\n🎉 所有 PAC 2D 图绘制完成！\n');