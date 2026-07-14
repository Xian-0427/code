clear; clc;
path_hfba = 'E:\wdp\GC\hfba_trial\';
path_out  = 'E:\wdp\GC\hfba_trial_divided\';
if ~exist(path_out,'dir'); mkdir(path_out); end
excel_file = 'C:\Users\lenovo\Desktop\脑区.xlsx';
T = readtable(excel_file, 'VariableNamingRule','preserve');
pt_col   = string(T.("编号"));
amyg_col = string(T.("杏仁核"));
smg_col  = string(T.("缘上回"));
channel_map = containers.Map;
channel_map('PT005') = [44,45,46,23,24,26,27,28,29];
channel_map('PT009') = [16,17,18,19,72,73,74,80,81];
channel_map('PT011') = [6,7,8,9,58,59,60,61,62];
channel_map('PT014') = [121,122,123,63,68,69];
channel_map('PT015') = [83,84,85,86];
channel_map('PT019') = [51,52,53,54,139,140,141,142,150,151,152,153,38,43,44,48];
channel_map('PT028') = [138,139,143,144,146];
channel_map('PT037') = [175,176,177,178,60,61,62,63];
channel_map('PT043') = [121,122,123,218,219];
channel_map('PT044') = [177,218,219,27,28,29,30,31,32,65,67,68];
channel_map('PT046') = [45,46,47,48,49,91,92,96];
channel_map('PT051') = [117,118,119,120,121];
channel_map('PT052') = [191,192,179,180,181,182,187];
channel_map('PT053') = [110,111,129,130,56,57,58,59,60,61,62,63,64,65,67,81,82,83];
channel_map('PT054') = [91,92,93,94];
channel_map('PT059') = [204,205,206,70,71,72];
files = dir(fullfile(path_hfba, 'PT*_*_HFBA.mat'));
for fi = 1:length(files)
    fname = files(fi).name;
    disp(['Processing: ' fname]);
    token = regexp(fname,'(PT\d{3})','match');
    pt = token{1};
    S = load(fullfile(path_hfba, fname));
    if isfield(S,'HFBA_trial')
        HFBA = S.HFBA_trial;
        mode3D = true;
    elseif isfield(S,'HFBA_ave')
        HFBA = S.HFBA_ave;
        mode3D = false;
    else
        error(['No HFBA variable in ' fname]);
    end
    chan_list = channel_map(pt);
    row_idx = find(pt_col == pt);
    amyg_str = amyg_col(row_idx);
    amyg_channels = str2double(split(amyg_str, ',')).';
    idx_amyg = ismember(chan_list, amyg_channels);
    if mode3D
        HFBA_amyg = HFBA(:, idx_amyg, :);
    else
        HFBA_amyg = HFBA(:, idx_amyg);
    end
    smg_str = smg_col(row_idx);
    smg_channels = str2double(split(smg_str, ',')).';
    idx_smg = ismember(chan_list, smg_channels);
    if mode3D
        HFBA_smg = HFBA(:, idx_smg, :);
    else
        HFBA_smg = HFBA(:, idx_smg);
    end
    out_amyg = strrep(fname, 'HFBA.mat', 'HFBA杏仁核.mat');
    out_smg  = strrep(fname, 'HFBA.mat', 'HFBA缘上回.mat');
    save(fullfile(path_out, out_amyg),'HFBA_amyg','-v7.3');
    save(fullfile(path_out, out_smg), 'HFBA_smg', '-v7.3');
end
disp('Done!');
