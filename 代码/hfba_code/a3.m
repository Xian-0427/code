%% === Step 4: 计算 Percentage Change 并保留 trial_id ===
clear; clc;

%% === 参数设置 ===
fs = 2000;
bl_before = 0.5;     % baseline: 前 0.5 s
baseline_points = round(bl_before * fs);

%% === 路径设置 ===
path_1 = 'D:\颜色审美\test1_基于lzx预处理\INS\epoched_top4_mid_bottom4\';
path_2 = 'D:\颜色审美\test1_基于lzx预处理\INS\perchange_top4_mid_bottom4\';

if ~exist(path_2, 'dir')
    mkdir(path_2);
end

file_list = dir(fullfile(path_1, '*.mat'));
fprintf('共检测到 %d 个 epoch 文件。\n\n', length(file_list));

%% =====================================================================
%% ============================ 主循环 =================================
%% =====================================================================

for file_i = 1:length(file_list)

    file_name = file_list(file_i).name;
    full_file = fullfile(path_1, file_name);

    S = load(full_file);
    vars = fieldnames(S);

    fprintf('\n=== [%d/%d] 处理文件: %s ===\n', ...
        file_i, length(file_list), file_name);

    %% === 自动识别 seeg 数据变量 ===
    data_var = '';
    trial_var = '';

    for v = 1:length(vars)
        var_name = vars{v};

        if startsWith(var_name, 'seeg_') && isnumeric(S.(var_name)) && ndims(S.(var_name)) == 3
            data_var = var_name;
        end

        if startsWith(var_name, 'trial_id_')
            trial_var = var_name;
        end
    end

    if isempty(data_var)
        warning('文件 %s 中未找到 seeg_* 三维数据变量，跳过。', file_name);
        disp(vars);
        continue;
    end

    if isempty(trial_var)
        warning('文件 %s 中未找到 trial_id_* 变量，跳过。', file_name);
        disp(vars);
        continue;
    end

    %% === 读取数据 ===
    X = S.(data_var);              % Time × Channel × Trial
    trial_id = S.(trial_var);      % 1 × Trial

    [t_num, c_num, epoch_num] = size(X);

    fprintf('使用数据变量: %s\n', data_var);
    fprintf('使用 trial 变量: %s\n', trial_var);
    fprintf('数据维度: Time=%d, Channel=%d, Trial=%d\n', ...
        t_num, c_num, epoch_num);

    %% === 检查 trial_id 数量 ===
    if length(trial_id) ~= epoch_num
        warning('文件 %s 中 trial_id 数量与 trial 数量不一致，跳过。', file_name);
        continue;
    end

    %% === 检查 baseline 长度 ===
    if baseline_points > t_num
        warning('文件 %s 时间点不足，无法提取 baseline，跳过。', file_name);
        continue;
    end

    base_idx = 1:baseline_points;

    %% === 初始化输出 ===
    per_change_dat = zeros(t_num, c_num, epoch_num);

    %% === 每个 trial、每个 channel 单独 Hilbert ===
    for tr = 1:epoch_num
        for ch = 1:c_num

            sig = double(X(:, ch, tr));

            % Hilbert 包络
            env = abs(hilbert(sig));

            % baseline 平均值
            baseline_ave = mean(env(base_idx), 'omitnan');

            if isnan(baseline_ave) || baseline_ave == 0
                baseline_ave = eps;
            end

            % Percentage Change
            per_change_dat(:, ch, tr) = ...
                (env - baseline_ave) / baseline_ave * 100;
        end
    end

    %% === 保存 ===
    [~, name_1, ~] = fileparts(file_name);
    s_name = fullfile(path_2, strcat(name_1, '_perc.mat'));

    save(s_name, ...
        'per_change_dat', ...
        'trial_id', ...
        'data_var', ...
        'trial_var', ...
        '-v7.3');

    fprintf('✅ 已保存: %s\n', s_name);

    clear S X trial_id per_change_dat;
end

fprintf('\n🎯 Step 4 完成：Percentage Change 已计算，trial_id 已保留。\n');