%%% By QXJ  有问题可直接联系我
%%% 需要先运行eeglab
%% com wjm
clear all;
clc;
path_1 = 'F:\SEEG临时导出数据\';
path_2 = 'F:\SEEG临时导出数据\';
srate = 500;
file_list = dir(fullfile(strcat(path_1,'*', num2str(srate), '_ref_LN_hp_notch.mat')));
file_list(ismember({file_list.name},{'.','..'})) = [];
l_band = 70;
h_band = 140;
band_width = 10;

for file_i = 1:1:length(file_list)
    file_name = file_list(file_i).name;
    [~, name_1, ext] = fileparts(file_name);
    eeg_data = importdata(strcat(path_1, file_name));
    n_ind = strfind(name_1, '_ref_LN_hp_notch');
    %figure(1);
    %plot(eeg_data(1:5000, 2));
    for f_i = l_band:band_width:h_band
        low_cut = f_i;
        high_cut = f_i + band_width;
        filter_data = eegfilt(eeg_data', srate, low_cut, high_cut); %firls
        %filter_data = eegfilt(eeg_data', srate, low_cut, high_cut, 0, 3*fix(srate/low_cut), 0, 'fir1', 0); %firl
        save(strcat(path_2, name_1(1:n_ind), 'filtered_',num2str(low_cut),'_', num2str(high_cut), ...
            '.mat'),'filter_data');
        clear filter_data;
    end
end
            
%             
%             
%     seeg_70_80 = eegfilt(eeg_data', srate, 70, 80);
%     seeg_80_90 = eegfilt(eeg_data', srate, 70, 80);
%     seeg_70_80 = eegfilt(eeg_data', srate, 70, 80);
%     seeg_70_80 = eegfilt(eeg_data', srate, 70, 80);
%     seeg_70_80 = eegfilt(eeg_data', srate, 70, 80);
%     seeg_70_80 = eegfilt(eeg_data', srate, 70, 80);
%     %seeg_70_80 = seeg_70.data.';
%     seeg_80 = pop_eegfiltnew(EEG, 'locutoff',80,'hicutoff',90);
%     seeg_80_90 = seeg_80.data.';
%     seeg_90 = pop_eegfiltnew(EEG, 'locutoff',90,'hicutoff',100);
%     seeg_90_100 = seeg_90.data.';
%     seeg_100 = pop_eegfiltnew(EEG, 'locutoff',100,'hicutoff',110);
%     seeg_100_110 = seeg_100.data.';
%     seeg_110 = pop_eegfiltnew(EEG, 'locutoff',110,'hicutoff',120);
%     seeg_110_120 = seeg_110.data.';
%     seeg_120 = pop_eegfiltnew(EEG, 'locutoff',120,'hicutoff',130);
%     seeg_120_130 = seeg_120.data.';
%     seeg_130 = pop_eegfiltnew(EEG, 'locutoff',130,'hicutoff',140);
%     seeg_130_140 = seeg_130.data.';
% 
%     save('Coo&Com_Com_sub_1_wjm_2000_seeg_70_80.mat', 'seeg_70_80');
%     save('Coo&Com_Com_sub_1_wjm_2000_seeg_80_90.mat', 'seeg_80_90');
%     save('Coo&Com_Com_sub_1_wjm_2000_seeg_90_100.mat', 'seeg_90_100');
%     save('Coo&Com_Com_sub_1_wjm_2000_seeg_100_110.mat', 'seeg_100_110');
%     save('Coo&Com_Com_sub_1_wjm_2000_seeg_110_120.mat', 'seeg_110_120');
%     save('Coo&Com_Com_sub_1_wjm_2000_seeg_120_130.mat', 'seeg_120_130');
%     save('Coo&Com_Com_sub_1_wjm_2000_seeg_130_140.mat', 'seeg_130_140');
%     
% end

