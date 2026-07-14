%% === 单被试 × 四脑区 × 单条件 HFBA（trial 平均）===
clear; clc;

%% ===== 参数 =====
fs = 2000;
subject = 'PT044';         % 修改单被试 ID
cond    = 'dislike';       % 修改条件：like / neutral / dislike

%% ===== 四脑区路径（trial-level HFBA）=====
roi_list = { ...
    'D:\颜色审美\test1_基于lzx预处理\Amygdala\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\supramarginal\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\HPC\HFBA_all_trial_top4_mid9_bottom4\', ...
    'D:\颜色审美\test1_基于lzx预处理\ACC\HFBA_all_trial_top4_mid9_bottom4\', ...
};

roi_names  = {'杏仁核','缘上回','海马体','梭状回'};

roi_colors = { ...
    [0.8 0.2 0.2], ...   % 杏仁核 红色
    [0.2 0.4 0.8], ...   % 缘上回 蓝色
    [0.1 0.7 0.3], ...   % 海马体 绿色
    [1.0 0.5 0.0], ...   % 梭状回 橙色
};

smooth_w = 60;   % 平滑窗口，点数

%% ===== 时间轴 =====
t = linspace(-0.5, 1.5, 4000);

%% ===== 创建图形 =====
figure('Color','w','Position',[150 150 950 560]); 
hold on;

%% ========================== 主循环：遍历脑区 ==========================
for ri = 1:length(roi_list)

    roi_path  = roi_list{ri};
    roi_label = roi_names{ri};
    col       = roi_colors{ri};

    %% ===== Step 5 HFBA 文件名 =====
    fname = sprintf('%s_%d_%s_HFBA.mat', subject, fs, cond);
    fpath = fullfile(roi_path, fname);

    if ~isfile(fpath)
        fprintf('✖ 缺失: %s\n', fpath);
        continue;
    end

    %% ===== 载入 HFBA =====
    S = load(fpath);

    if ~isfield(S, 'HFBA')
        warning('%s 中没有 HFBA 变量，跳过。', fpath);
        continue;
    end

    HFBA = S.HFBA;       % T × trial 或 T × chan × trial

    if isfield(S, 'trial_id')
        trial_id = S.trial_id;
    else
        trial_id = [];
    end

    %% ===== 统一成 T × trial =====
    if ndims(HFBA) == 3
        % 如果有通道维，先对通道平均
        HFBA = squeeze(mean(HFBA, 2, 'omitnan'));   % T × trial
    end

    % 如果变成 trial × T，则自动转置
    if size(HFBA, 1) ~= length(t) && size(HFBA, 2) == length(t)
        HFBA = HFBA';
    end

    %% ===== 检查尺寸 =====
    [T, Ntrial] = size(HFBA);

    if T ~= length(t)
        warning('%s 的时间点数量为 %d，不等于时间轴 4000，跳过。', roi_label, T);
        continue;
    end

    fprintf('ROI %s: trial 数 = %d\n', roi_label, Ntrial);

    %% ===== 跨 trial 平均 =====
    roi_curve = mean(HFBA, 2, 'omitnan');   % T × 1

    %% ===== 转百分比 =====
    % 如果 Step 5 中 HFBA 已经除以 100，这里乘 100 用于图上显示百分比
    roi_curve = roi_curve * 100;

    %% ===== 平滑处理 =====
    roi_curve_s = smoothdata(roi_curve, 'movmean', smooth_w);

    %% ===== 绘图 =====
    plot(t, roi_curve_s, ...
        'LineWidth', 2.4, ...
        'Color', col, ...
        'DisplayName', sprintf('%s (trial=%d)', roi_label, Ntrial));
end

%% ========================== 图形美化 ==========================
xline(0, '--k', '刺激开始', ...
    'LineWidth', 1.3, ...
    'FontSize', 13, ...
    'HandleVisibility', 'off');

yline(0, '--k', 'HandleVisibility', 'off');

xlabel('时间 (秒)', 'FontSize', 15);
ylabel('ΔHFBA（trial均值，百分比变化）', 'FontSize', 15);

title(sprintf('单被试 %s | 条件: %s | 四脑区 HFBA（trial平均）', subject, cond), ...
    'FontSize', 15, ...
    'FontWeight', 'bold');

legend('Location', 'best', 'Box', 'off');
grid on;

set(gca, ...
    'FontSize', 13, ...
    'TickDir', 'out', ...
    'LineWidth', 1.1);

xlim([-0.5 1.5]);
box off;