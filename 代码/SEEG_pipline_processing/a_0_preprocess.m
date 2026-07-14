%%% By QXJ  有问题可直接联系我
%%% Preprocess
%% com wjm
path_1 = 'D:\lzx_color rating\PT005_csy\';
path_2 = 'D:\lzx_color rating\PT005_csy\pre_process_Laplacian\';
file_list = dir(fullfile(path_1,'*.edf'));
file_list(ismember({file_list.name},{'.','..'})) = [];
for file_i = 1:1:length(file_list)
    file_name = file_list(file_i).name;
    [~, name_1, ext] = fileparts(file_name);
    ALL_data = pop_biosig(strcat(path_1, file_name), 'importevent','off');  %load edf file
    
    ALL_data = pop_resample(ALL_data, 2000); %降采样2000

    seeg_2d = ALL_data.data';
    ALL_data.data = [];
    fs = ALL_data.srate;
    x = size(seeg_2d, 1);  % 行数（时间点数目）
    %y = size(seeg_2d, 2);   %列数（通道数）
    seeg_chan = ALL_data.chanlocs;
    seeg_chan = struct2cell(seeg_chan);
    seeg_chan = seeg_chan';
    seeg_chan = seeg_chan(:, 1);
    %seeg_chan = importdata(strcat(path_1, name_1, '_chan_info.txt'));
    %same_seeg_CH1 = seeg_chan(1, :);
    %same_seeg_CH2 = seeg_chan(2, :);
    save(strcat(path_1, name_1, '_channel_locs.mat'), 'seeg_chan');
    y = find(ismember(seeg_chan, {'FP1','Fp1','fp1'}));
    if isempty(y)
        y = length(seeg_chan);
    end
%     chan_label = {ALL_data.chanlocs.labels};
%     c_n = 0;
%     while(~isempty(chan_label))
%         chan_in = chan_label{1};
%         chan_in_str = chan_in(isstrprop(chan_in, 'alpha'));
%         ind_1 = strmatch(chan_in_str, chan_label);
%         same_seeg_CH1 = [same_seeg_CH1, c_n+ind_1(1)];
%         same_seeg_CH2 = [same_seeg_CH2, c_n+ind_1(end)];
%         c_n = c_n + length(ind_1);
%         chan_label(ind_1) = [];
%     end
    
    % seeg信号预处理
    % 先做参考
    % 3. 参考 Laplacian reference 对seeg_hp进行重参考
    %same_seeg_CH1 = [1 17 29 41 55 69 83 95 111 123];   % 每个电极棒的顶点-需要修改
    %same_seeg_CH2 = [16 28 40 54 68 82 94 110 122 138];   %每个电极棒的另一个顶点-需要修改
    seeg_ref = zeros(x, y);
    for i = 1:1:y-1
        if i == 1 ||~strcmp(seeg_chan{i}(isstrprop(seeg_chan{i},'alpha')),seeg_chan{i-1}(isstrprop(seeg_chan{i-1},'alpha')))
            seeg_ref(:, i) = seeg_2d(:, i) - seeg_2d(:, i+1);
        elseif i == y ||~strcmp(seeg_chan{i}(isstrprop(seeg_chan{i},'alpha')),seeg_chan{i+1}(isstrprop(seeg_chan{i+1},'alpha')))
            seeg_ref(:, i) = seeg_2d(:, i) - seeg_2d(:, i-1);
        else
            seeg_ref(:, i) = seeg_2d(:, i) - 1/2 * (seeg_2d(:, i-1) + seeg_2d(:, i+1));
        end
    end

%     for i = 1:1:y
%         if ismember(i, same_seeg_CH1)
%             seeg_ref(:, i) = seeg_2d(:, i) - seeg_2d(:, i+1);
%         elseif ismember(i, same_seeg_CH2)
%             seeg_ref(:, i) = seeg_2d(:, i) - seeg_2d(:, i-1);
%         else
%             seeg_ref(:, i) = seeg_2d(:, i) - 1/2 * (seeg_2d(:, i-1) + seeg_2d(:, i+1));
%         end
%     end
    seeg_2d = [];
    save(strcat(path_2, name_1, '_ref.mat'), 'seeg_ref');
    % 预处理结束

    % 1. 高通滤波 0.5Hz
    %fs = 10000;   %采样频率
    fn = fs/2;              % Nyquist frequency
    n = 4;   %滤波阶数
    fc = 0.5;
    Wn = fc/fn;  
    ftype = 'high';   %滤波类型
    [c, d] = butter(n, Wn, ftype);
    seeg_hp = zeros(x, y);
    for i = 1:1:y
        seeg_hp(:, i) = filter(c, d, seeg_ref(:, i));    %对seeg_ref的每列信号进行滤波
    end
    save(strcat(path_2, name_1, '_ref_LN_hp.mat'), 'seeg_hp');
    clear seeg_ref;
    % 2.notch filter 50Hz
    %fs = 2000;   %采样频率
    f0 = 50;                % notch frequency
    fn = fs/2;              % Nyquist frequency
    w0 = f0/fn;      % ratio of notch freq. to Nyquist freq.
    bw = w0/35;     % Q-factor = 35
    [p, q] = iirnotch(w0, bw);
    seeg_hp_notch = zeros(x, y);
    for i = 1:1:size(seeg_hp, 2)
        seeg_hp_notch(:, i) = filter(p, q, seeg_hp(:, i));    %对seeg_2d的每列信号进行滤波
    end
    save(strcat(path_2, name_1, '_ref_LN_hp_notch.mat'), 'seeg_hp_notch');
    clear seeg_hp;
    clear seeg_hp_notch;
    
    ref_dat = load(strcat(path_2, name_1, '_ref.mat'));
    seeg_ref = ref_dat.seeg_ref;
    clear ref_dat;
    % 3. 去除所有线路噪声过大的通道
    % (1) 在每个通道上应用了一个50 Hz的二阶IIR峰值滤波器
    %fs = 2000;   %采样频率
    f0 = 50;                % peak frequency
    fn = fs/2;              % Nyquist frequency
    w0 = f0/fn;      % ratio of notch freq. to Nyquist freq.
    bw = w0/35;     % Q-factor = 35
    [a, b] = iirpeak(w0, bw);

    seeg_iir = zeros(size(seeg_ref));
    for i = 1:1:size(seeg_ref, 2)
        seeg_iir(:, i) = filter(a, b, seeg_ref(:, i));    %对seeg_2d的每列信号进行滤波
    end
    clear seeg_ref;
    % (2) 计算每个通道的LN
    LN = zeros(y);
    for i = 1:1:size(seeg_iir, 2)
        LN(i) = mean(seeg_iir(:, i).^2); 
    end

    % (3) 将所有通道的seeg_irr信号放在一个列向量中
    seeg_iir_all = seeg_iir(:);

    % (4) 计算threshold，并找出超过该阈值的通道
    threshold = median(seeg_iir_all) + 10 * mad(seeg_iir_all);
    j = 1;
    for i = 1:1:size(seeg_iir, 2)
        if LN(i) > threshold
            badChannel(j) = i;
            j= j + 1;
        end 
    end
    if exist('badChannel', 'var')
        save(strcat(path_2, name_1, '_BadChannel.mat'), 'badChannel');
    end
    clear seeg_iir;
    clear seeg_iir_all;
    % 需要手动删除LN大的通道
end