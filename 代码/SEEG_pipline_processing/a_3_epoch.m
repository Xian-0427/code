%%% By QXJ  有问题可直接联系我
%%% 数据分段
%% com wjm
clear all;
path_1 = 'D:\lzx_color rating\PT005_csy\Calligraphy Aesthetics\';
path_2 = 'D:\lzx_color rating\PT005_csy\pre_process\';
path_3 = 'D:\lzx_color rating\PT005_csy\epoched_0_0\';
srate = 2000;
base_line = 0.3;
task_t = 1.5;
event_list = dir(fullfile(strcat(path_1, '*_event.mat')));
band_list = [0, 0];
mark_list = importdata('D:\lzx_color rating\PT005_csy\行为学数据\PT005_csy_typeface_select.mat');



for event_i = 1:1:length(event_list)
    event_file_name = event_list(event_i).name;
    [~, name_1, ~] = fileparts(event_file_name);
    event_data = importdata(strcat(path_1,event_file_name));
    t_list = event_data(:, 1);
    event_1 = event_data(:, 2);
    event_like = mark_list.like_colors;
    event_dislike = mark_list.dilike_colors;
    event_neutral = mark_list.neutral_colors;
    sub_name_ind = strfind(name_1, 'event');
    b_i = 1;
    
    %------------------------------------------------------like, dislike,
    %neutral lantency--------------------------------------------------
    like_ind_1 = find(ismember(event_1, event_like) == 1);
    dislike_ind_1 = find(ismember(event_1, event_dislike) == 1);
    neu_ind_1 = find(ismember(event_1, event_neutral) == 1);
    %--------------------------------------------------------------------
    
    for band_i = 1:1:length(band_list) - 1
        s_band = band_list(band_i);
        p_band = band_list(band_i + 1);
        if s_band == p_band  % load raw eeg data
            eeg_file = dir(fullfile(strcat(path_2, name_1(1:sub_name_ind - 1),'*_bipolar_hp_notch','.mat')));
            eeg_data = importdata(strcat(path_2, eeg_file.name));
            [~, chann_num] = size(eeg_data);
        else
            eeg_file = dir(fullfile(strcat(path_2, name_1(1:sub_name_ind - 1),'*',num2str(s_band),'_', num2str(p_band),'.mat')));
            eeg_data = importdata(strcat(path_2, eeg_file.name));
            eeg_data = eeg_data';
            [~, chann_num] = size(eeg_data);
        end
       
        %------------------------------------------------------like, dislike, neutral epoch---------------------------------------------------------
        
        seeg_like = zeros(srate*(base_line + task_t), chann_num, length(like_ind_1));
        for l_i = 1:1:length(like_ind_1)
            t_s = t_list(like_ind_1(l_i));
            seeg_like(:, :, l_i) = eeg_data( (1 + round((t_s - t_list(1))*srate) - base_line * srate):(round((t_s - t_list(1))*srate) + task_t * srate), :);
        end
        s_name_1 = strcat(path_3, name_1(1:sub_name_ind - 1),num2str(srate),'_like_epoch_',num2str(s_band),'_', num2str(p_band),'.mat');
        save(s_name_1, 'seeg_like');
         
        
        seeg_dislike = zeros(srate*(base_line + task_t), chann_num, length(dislike_ind_1));
        for l_i = 1:1:length(dislike_ind_1)
            t_s = t_list(dislike_ind_1(l_i));
            seeg_dislike(:, :, l_i) = eeg_data( (1 + round((t_s - t_list(1))*srate) - base_line * srate):(round((t_s - t_list(1))*srate) + task_t * srate), :);
        end
        s_name_2 = strcat(path_3, name_1(1:sub_name_ind - 1),num2str(srate),'_dislike_epoch_',num2str(s_band),'_', num2str(p_band),'.mat');
        save(s_name_2, 'seeg_dislike');
        
        
        seeg_neu = zeros(srate*(base_line + task_t), chann_num, length(neu_ind_1));
        for l_i = 1:1:length(neu_ind_1)
            t_s = t_list(neu_ind_1(l_i));
            seeg_neu(:, :, l_i) = eeg_data( (1 + round((t_s - t_list(1))*srate) - base_line * srate):(round((t_s - t_list(1))*srate) + task_t * srate), :);
        end
        s_name_3 = strcat(path_3, name_1(1:sub_name_ind - 1),num2str(srate),'_neutral_epoch_',num2str(s_band),'_', num2str(p_band),'.mat');
        save(s_name_3, 'seeg_neu');
        %------------------------------------------------------------------------------------------------------------------------------------------
        clear eeg_data;
        clear seeg_like;
        clear seeg_dislike;
        clear seeg_neu;
    end
    
end
    
% 
% mark_1 = importdata('F:\SEEG临时导出数据\sub_1_wjm_500.txt');
% mark_1_t = mark_1.textdata(:, 1);
% for i = 1:1:length(mark_1_t)
%     t_1 = mark_1_t{i};
%     t_2 = str2double(t_1);
%     time_1(i) = t_2;
% end
% 
% for i = 1:1:length(time_1)-1
%     ind_1(i) = time_1(i+1) - time_1(1);
% end
% 
% bl = 1 * 2000;  % baseline 1s
% task = 5 * 2000;  %task 5s
% sum = bl + task;
% 
% %% 70-80
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_70_80.mat');
% 
% %zeros(时间, 电极通道数, Mark数)
% seeg_epoch = zeros(sum, 138, 40);
% for i = 1:1:40
%     seeg_epoch(:, :, i) = seeg_70_80((1 + ind_1(i)*2000 - bl): (ind_1(i)*2000 + task), :);   % baseline 1s，task 5s
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_70_80_epoch_3D.mat', 'seeg_epoch');
% 
% %seeg_epoch转成二维数组
% for i = 1:1:40
%     seeg_epoch_2d(1+(i-1)*sum:i*sum, :) = seeg_epoch(:, :, i);
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_70_80_epoch_2D.mat', 'seeg_epoch_2d');
% 
% 
% %% 80-90
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_80_90.mat');
% 
% %zeros(时间, 电极通道数, Mark数)
% seeg_epoch = zeros(sum, 138, 40);
% for i = 1:1:40
%     seeg_epoch(:, :, i) = seeg_70_80((1 + ind_1(i)*2000 - bl): (ind_1(i)*2000 + task), :);   % baseline 1s，task 5s
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_80_90_epoch_3D.mat', 'seeg_epoch');
% 
% %seeg_epoch转成二维数组
% for i = 1:1:40
%     seeg_epoch_2d(1+(i-1)*sum:i*sum, :) = seeg_epoch(:, :, i);
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_80_90_epoch_2D.mat', 'seeg_epoch_2d');
% 
% 
% %% 90-100
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_90_100.mat');
% 
% %zeros(时间, 电极通道数, Mark数)
% seeg_epoch = zeros(sum, 138, 40);
% for i = 1:1:40
%     seeg_epoch(:, :, i) = seeg_90_100((1 + ind_1(i)*2000 - bl): (ind_1(i)*2000 + task), :);   % baseline 1s，task 5s
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_90_100_epoch_3D.mat', 'seeg_epoch');
% 
% %seeg_epoch转成二维数组
% for i = 1:1:40
%     seeg_epoch_2d(1+(i-1)*sum:i*sum, :) = seeg_epoch(:, :, i);
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_90_100_epoch_2D.mat', 'seeg_epoch_2d');
% 
% %% 100-110
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_100_110.mat');
% 
% %zeros(时间, 电极通道数, Mark数)
% seeg_epoch = zeros(sum, 138, 40);
% for i = 1:1:40
%     seeg_epoch(:, :, i) = seeg_100_110((1 + ind_1(i)*2000 - bl): (ind_1(i)*2000 + task), :);   % baseline 1s，task 5s
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_100_110_epoch_3D.mat', 'seeg_epoch');
% 
% %seeg_epoch转成二维数组
% for i = 1:1:40
%     seeg_epoch_2d(1+(i-1)*sum:i*sum, :) = seeg_epoch(:, :, i);
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_100_110_epoch_2D.mat', 'seeg_epoch_2d');
% 
% %% 110-120
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_110_120.mat');
% 
% %zeros(时间, 电极通道数, Mark数)
% seeg_epoch = zeros(sum, 138, 40);
% for i = 1:1:40
%     seeg_epoch(:, :, i) = seeg_110_120((1 + ind_1(i)*2000 - bl): (ind_1(i)*2000 + task), :);   % baseline 1s，task 5s
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_110_120_epoch_3D.mat', 'seeg_epoch');
% 
% %seeg_epoch转成二维数组
% for i = 1:1:40
%     seeg_epoch_2d(1+(i-1)*sum:i*sum, :) = seeg_epoch(:, :, i);
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_110_120_epoch_2D.mat', 'seeg_epoch_2d');
% 
% 
% %% 120-130
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_120_130.mat');
% 
% %zeros(时间, 电极通道数, Mark数)
% seeg_epoch = zeros(sum, 138, 40);
% for i = 1:1:40
%     seeg_epoch(:, :, i) = seeg_120_130((1 + ind_1(i)*2000 - bl): (ind_1(i)*2000 + task), :);   % baseline 1s，task 5s
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_120_130_epoch_3D.mat', 'seeg_epoch');
% 
% %seeg_epoch转成二维数组
% for i = 1:1:40
%     seeg_epoch_2d(1+(i-1)*sum:i*sum, :) = seeg_epoch(:, :, i);
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_120_130_epoch_2D.mat', 'seeg_epoch_2d');
% 
% 
% %% 130-140
% load('Coo&Com_Com_sub_1_wjm_2000_seeg_130_140.mat');
% 
% %zeros(时间, 电极通道数, Mark数)
% seeg_epoch = zeros(sum, 138, 40);
% for i = 1:1:40
%     seeg_epoch(:, :, i) = seeg_130_140((1 + ind_1(i)*2000 - bl): (ind_1(i)*2000 + task), :);   % baseline 1s，task 5s
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_130_140_epoch_3D.mat', 'seeg_epoch');
% 
% %seeg_epoch转成二维数组
% for i = 1:1:40
%     seeg_epoch_2d(1+(i-1)*sum:i*sum, :) = seeg_epoch(:, :, i);
% end
% save('Coo&Com_Com_sub_1_wjm_2000_seeg_130_140_epoch_2D.mat', 'seeg_epoch_2d');
