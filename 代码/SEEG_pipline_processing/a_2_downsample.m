clear all;
clc;
path_1 = 'I:\SEEG实验数据汇总整理\IAPS\pre_process\re_ref\';
path_2 = 'I:\SEEG实验数据汇总整理\IAPS\pre_process\downsample\';

pre_srate = 10000;
post_srate = 2000;
trial_flag = 0;

file_list = dir(fullfile(strcat(path_1, '*_',num2str(pre_srate),'_ref_LN_hp_notch.mat')));
file_list(ismember({file_list.name},{'.','..'})) = [];
for file_i = 1:1:length(file_list)
    file_name = file_list(file_i).name;
    [~, name_1, ext] = fileparts(file_name);
    raw_data = importdata(strcat(path_1, file_name));
    EEG.data = raw_data';
    clear raw_data;
    EEG.srate = pre_srate;
    EEG.event = [];
    EEG.setname = [];
    EEG.xmin = 0;
    if trial_flag == 0  %continues
        [EEG.nbchan, EEG.pnts] = size(EEG.data);
        EEG.trials = 1;
    else
        [EEG.nbchan, EEG.pnts, EEG.trials] = size(EEG.data);  %epoch
    end
    [EEG, ~] = pop_resample(EEG, post_srate);
    f_data = EEG.data';
    clear EEG.data;
    ind_1 = strfind(name_1, num2str(pre_srate));
    save(strcat(path_2, name_1(1:ind_1 - 1), num2str(post_srate), '_ref_LN_hp_notch.mat'), 'f_data');
    
end