%% By QXJ  有问题可直接联系我
%%% 计算task期间HFBA相对于baseline的百分比变化
%% com wjm
clear;
% 每个epoch的时间点数
fs = 500;  %sampling frequency in Hz
bl_before = 0.3; % 需求的baseline时长，考虑到边际效应，Hilbert变换后的ROI时间窗应比原来的要小
bl_after = 0.2;
task_t = 1;
task_1 = 1.5;
%t_time = 4;  % task取4s
%bl_time = t_time*0.2;  % baseline取task的20%
%sum = t_time + bl_time;  % 每个epoch的总时间
% eve_epoch_num = sum * fs;   % 每个epoch的时间点数

path_1 = 'F:\SEEG临时导出数据\epoch\';
path_2 = 'F:\SEEG临时导出数据\perchange\';
file_list = dir(fullfile(strcat(path_1, '*.mat')));
for file_i = 1:1:length(file_list)
    file_name = file_list(file_i).name;
    seeg_dat = importdata(strcat(path_1, file_name));
    [t_num, c_num, epoch_num] = size(seeg_dat);
    dat_len = t_num * epoch_num;
    con_dat = reshape(seeg_dat, dat_len, c_num);
    % Hilbert
    y = hilbert(con_dat);
     clear con_dat;
    env = abs(y);
    % percentage change from baseline of 1000 ms and averaged
    per_change = env;
    baseline_ave = zeros(1, epoch_num);
    data_1 = zeros((bl_after + task_t)*fs, c_num, epoch_num);
    for j = 1:1:epoch_num   % epoch
        for k = 1:1:c_num   % 通道
            % 1000 ms baseline 求平均值
            baseline_ave(j) = mean(per_change((j-1) * t_num + 1 + (bl_before - bl_after) * fs : (j-1) * t_num + bl_before * fs, k));  
            % 通道中其余每一个值相对于baseling_ave的percantage change
            per_change((j-1)*t_num+1:j * t_num, k) = ((per_change((j-1)*t_num+1:j*t_num, k) - baseline_ave(j))/baseline_ave(j)) * 1;
            data_1(:, k, j) = ((per_change((j-1)*t_num + 1 + (bl_before - bl_after)*fs:j*t_num - (task_1 - task_t) * fs, k) - baseline_ave(j))/baseline_ave(j)) * 1;
        end
    end
    per_change_dat = reshape(per_change, t_num, c_num, epoch_num);
    [~, name_1, ~] = fileparts(file_name);
    s_name = strcat(path_2, name_1, '_perc.mat');
    save(s_name, 'per_change_dat');
    
end

% %70-80
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_70_80_epoch_2D.mat');
% x = seeg_epoch_2d;
% m = size(x, 1);
% n = size(x, 2);
% eve_epoch_num_bef = m/40;
% 
% % Hilbert
% y = hilbert(x);
% env = abs(y);
% 
% % percentage change from baseline of 1000 ms and averaged
% per_change = env;
% baseline_ave = zeros(1, 40);
% for j = 1:1:40   % epoch
%     for k = 1:1:n   % 通道
%         % 1000 ms baseline 求平均值
%         baseline_ave(j) = mean(per_change((j-1)*eve_epoch_num_bef + 1:(j-1)*eve_epoch_num_bef + bl_before*fs, k));  
%         % 通道中其余每一个值相对于baseling_ave的percantage change
%         per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%     end
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_70_80_epoch_perc.mat','per_change');
% 

% %80-90
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_80_90_epoch_2D.mat');
% x = seeg_epoch_2d;
% m = size(x, 1);
% n = size(x, 2);
% eve_epoch_num_bef = m/40;
% 
% % Hilbert
% y = hilbert(x);
% env = abs(y);
% 
% % percentage change from baseline of 1000 ms and averaged
% per_change = env;
% baseline_ave = zeros(1, 40);
% for j = 1:1:40   % epoch
%     for k = 1:1:n   % 通道
%         % 1000 ms baseline 求平均值
%         baseline_ave(j) = mean(per_change((j-1)*eve_epoch_num_bef + 1:(j-1)*eve_epoch_num_bef + bl_before*fs, k));        
%         % 通道中其余每一个值相对于baseling_ave的percantage change
%         per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%     end
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_80_90_epoch_perc.mat','per_change');
% 

% 
% %90-100
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_90_100_epoch_2D.mat');
% x = seeg_epoch_2d;
% m = size(x, 1);
% n = size(x, 2);
% eve_epoch_num_bef = m/40;
% 
% % Hilbert
% y = hilbert(x);
% env = abs(y);
% 
% % percentage change from baseline of 1000 ms and averaged
% per_change = env;
% baseline_ave = zeros(1, 40);
% for j = 1:1:40   % epoch
%     for k = 1:1:n   % 通道
%         % 1000 ms baseline 求平均值
%         baseline_ave(j) = mean(per_change((j-1)*eve_epoch_num_bef + 1:(j-1)*eve_epoch_num_bef + bl_before*fs, k)); 
%         % 通道中其余每一个值相对于baseling_ave的percantage change
%         per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%     end
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_90_100_epoch_perc.mat','per_change');
% 
% 
% 
% %100-110
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_100_110_epoch_2D.mat');
% x = seeg_epoch_2d;
% m = size(x, 1);
% n = size(x, 2);
% eve_epoch_num_bef = m/40;
% 
% % Hilbert
% y = hilbert(x);
% env = abs(y);
% 
% 
% % percentage change from baseline of 1000 ms and averaged
% per_change = env;
% baseline_ave = zeros(1, 40);
% for j = 1:1:40   % epoch
%     for k = 1:1:n   % 通道
%         % 1000 ms baseline 求平均值
%         baseline_ave(j) = mean(per_change((j-1)*eve_epoch_num_bef + 1:(j-1)*eve_epoch_num_bef + bl_before*fs, k));  
%         % 通道中其余每一个值相对于baseling_ave的percantage change
%         %per_change((j-1)*eve_epoch_num_bef+1*fs+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1*fs+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%         per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%     end
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_100_110_epoch_perc.mat','per_change');
% 
% 
% 
% %110-120
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_110_120_epoch_2D.mat');
% x = seeg_epoch_2d;
% m = size(x, 1);
% n = size(x, 2);
% eve_epoch_num_bef = m/40;
% 
% % Hilbert
% y = hilbert(x);
% env = abs(y);
% 
% % percentage change from baseline of 1000 ms and averaged
% per_change = env;
% baseline_ave = zeros(1, 40);
% for j = 1:1:40   % epoch
%     for k = 1:1:n   % 通道
%         % 1000 ms baseline 求平均值
%         baseline_ave(j) = mean(per_change((j-1)*eve_epoch_num_bef + 1:(j-1)*eve_epoch_num_bef + bl_before*fs, k));   
%         % 通道中其余每一个值相对于baseling_ave的percantage change
%         %per_change((j-1)*eve_epoch_num_bef+1*fs+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1*fs+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%         per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%     end
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_110_120_epoch_perc.mat','per_change');
% 
% 
% %120-130
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_120_130_epoch_2D.mat');
% x = seeg_epoch_2d;
% m = size(x, 1);
% n = size(x, 2);
% eve_epoch_num_bef = m/40;
% 
% % Hilbert
% y = hilbert(x);
% env = abs(y);
% 
% % percentage change from baseline of 1000 ms and averaged
% per_change = env;
% baseline_ave = zeros(1, 40);
% for j = 1:1:40   % epoch
%     for k = 1:1:n   % 通道
%         % 1000 ms baseline 求平均值
%         baseline_ave(j) = mean(per_change((j-1)*eve_epoch_num_bef + 1:(j-1)*eve_epoch_num_bef + bl_before*fs, k));  
%         % 通道中其余每一个值相对于baseling_ave的percantage change
%         %per_change((j-1)*eve_epoch_num_bef+1*fs+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1*fs+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%         per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%     end
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_120_130_epoch_perc.mat','per_change');
% 
% 
% %130-140
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_130_140_epoch_2D.mat');
% x = seeg_epoch_2d;
% m = size(x, 1);
% n = size(x, 2);
% eve_epoch_num_bef = m/40;
% 
% % Hilbert
% y = hilbert(x);
% env = abs(y);
% 
% % percentage change from baseline of 1000 ms and averaged
% per_change = env;
% baseline_ave = zeros(1, 40);
% for j = 1:1:40   % epoch
%     for k = 1:1:n   % 通道
%         % 1000 ms baseline 求平均值
%         baseline_ave(j) = mean(per_change((j-1)*eve_epoch_num_bef + 1:(j-1)*eve_epoch_num_bef + bl_before*fs, k));   
%         % 通道中其余每一个值相对于baseling_ave的percantage change
%         %per_change((j-1)*eve_epoch_num_bef+1*fs+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1*fs+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%         per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) = ((per_change((j-1)*eve_epoch_num_bef+1:j*eve_epoch_num_bef, k) - baseline_ave(j))/baseline_ave(j)) * 1;
%     end
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_130_140_epoch_perc.mat','per_change');
