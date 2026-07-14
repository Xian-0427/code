%%% By QXJ  有问题可直接联系我
%%% 选出需要的电极，求平均
%% com wjm
clear all;
path_1 = 'F:\SEEG临时导出数据\';
path_2 = 'F:\SEEG临时导出数据\perchange\';
path_3 = 'F:\SEEG临时导出数据\perchange\HFBA\';
srate = 500;
event_list = dir(fullfile(strcat(path_1, '*_event.mat')));
band_list = [70:10:150];
band_len = length(band_list) - 1;
for sub_i = 1:1:length(event_list)
    sub_name = event_list(sub_i).name;
     [~, name_1, ~] = fileparts(sub_name);
     sub_name_ind = strfind(name_1, 'event');
     all_band_data = [];
     for band_i = 1:1:length(band_list) - 1
         s_band = band_list(band_i);
         p_band = band_list(band_i + 1);
         eeg_file = dir(fullfile(strcat(path_2, name_1(1:sub_name_ind - 1),num2str(srate),'_like_','*',num2str(s_band),'_', num2str(p_band),'_perc.mat')));
         eeg_data = importdata(strcat(path_2, eeg_file.name));
         if band_i == 1
             all_band_data = eeg_data;
         else
             all_band_data = all_band_data + eeg_data;
         end
     end
     all_band_data = all_band_data./(length(band_list) - 1);
     %HFBA_ave_all = mean(all_band_data, 2);
     HFBA_ave = mean(all_band_data, 3);
     s_name_1 = strcat(path_3, name_1(1:sub_name_ind - 1), num2str(srate),'_like_HFBA.mat');
     save(s_name_1,'HFBA_ave');
end

% load('Coo&Com_Com_sub_1_wjm_2000_seeg_70_80_epoch_perc.mat');
% x_70_80 = per_change;
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_80_90_epoch_perc.mat');
% x_80_90 = per_change;
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_90_100_epoch_perc.mat');
% x_90_100 = per_change;
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_100_110_epoch_perc.mat');
% x_100_110 = per_change;
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_110_120_epoch_perc.mat');
% x_110_120 = per_change;
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_120_130_epoch_perc.mat');
% x_120_130 = per_change;
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_130_140_epoch_perc.mat');
% x_130_140 = per_change;
% 
% fi = (x_70_80(:, 70:71) + x_80_90(:, 70:71) + x_90_100(:, 70:71) + x_100_110(:, 70:71) + x_110_120(:, 70:71) + x_120_130(:, 70:71) + x_130_140(:, 70:71))/7;
% 
% HFBA_ave_all = mean(fi, 2);   % fi，求每一行的平均值，得到一个列向量
% 
% seg = size(HFBA_ave_all,1)/40 * ones(1, 40);   %seg是一个40列的行向量，值都为epoch的点数
% epoch = mat2cell(HFBA_ave_all, seg, 1);   % 把epoch提取出来
% 
% % 将epoch 按照一个trial一列来拼接
% all_epoch = epoch{1};
% for i = 2:1:40
%     all_epoch = [all_epoch,epoch{i}];
% end
% 
% HFBA_ave = mean(all_epoch, 2);    % 所有trial的数据求平均
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_epoch_HFBA_baseline_Fi.mat','HFBA_ave');
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_epoch_HFBA_allepoch_baseline_Fi.mat','all_epoch');