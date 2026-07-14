%% === 单脑区：Like / Neutral / Dislike HFBA ===
clear; clc;

%% ================= 参数 =================
fs = 2000;
smooth_w = 200;

%% ===== 输入脑区 =====
roi = input('请输入脑区缩写（如 Amygdala、HPC、FG、PCU、supramarginal）：','s');

%% ================= 路径 =================
root_path = 'D:\颜色审美\test1_基于lzx预处理';

roi_path = fullfile(root_path,...
    roi,...
    'HFBA_all_trial_top4_mid9_bottom4');

if ~exist(roi_path,'dir')
    error('脑区路径不存在：%s',roi_path);
end

%% ===== 三个条件 =====
conditions = {'like','neutral','dislike'};

colors = [
0.90 0.20 0.20      % blue0.20 0.45 0.90
0.25 0.65 0.25      % green
0.20 0.45 0.90      % red
];

%% ===== 被试 =====
subjects = {...
'PT005','PT009','PT011','PT014','PT015','PT019',...
'PT028','PT037','PT043','PT044','PT046',...
'PT051','PT052','PT053','PT054','PT059'};

%% ===== 时间 =====
t = linspace(-0.5,1.5,4000);

%% ====================================================
figure('color','w',...
    'position',[300 180 900 550]);

hold on

peak_info = struct();

%% ====================================================
for ci = 1:3

    cond = conditions{ci};

    group_mat = [];

    fprintf('\n=====================\n');
    fprintf('%s\n',upper(cond));

    for si = 1:length(subjects)

        sub = subjects{si};

        fname = sprintf('%s_%d_%s_HFBA.mat',...
            sub,fs,cond);

        fpath = fullfile(roi_path,fname);

        if ~exist(fpath,'file')
            continue;
        end

        S = load(fpath);

        if ~isfield(S,'HFBA')
            continue;
        end

        dat = S.HFBA;

        if size(dat,1)<size(dat,2)
            dat = dat';
        end

        dat = dat(:,all(~isnan(dat)));

        if isempty(dat)
            continue;
        end

        curve = mean(dat,2,'omitnan')*100;

        if length(curve)~=length(t)
            continue;
        end

        group_mat(:,end+1)=curve;

    end

    Nsub = size(group_mat,2);

    if Nsub==0
        warning('%s 无数据',cond);
        continue;
    end

    %% 平均+SEM
    mean_curve = mean(group_mat,2,'omitnan');

    sem_curve = std(group_mat,0,2,'omitnan')/sqrt(Nsub);

    mean_curve = smoothdata(mean_curve,'movmean',smooth_w);

    sem_curve = smoothdata(sem_curve,'movmean',smooth_w);

    %% 阴影
    fill([t fliplr(t)],...
         [(mean_curve+sem_curve)' ...
          fliplr((mean_curve-sem_curve)')],...
         colors(ci,:),...
         'FaceAlpha',0.15,...
         'EdgeColor','none',...
         'HandleVisibility','off');

    %% 曲线
    plot(t,...
         mean_curve,...
         'Color',colors(ci,:),...
         'LineWidth',2.8,...
         'DisplayName',...
         sprintf('%s (n=%d)',cond,Nsub));

    %% 峰值
    idx = t>=0;

    [pk,id] = max(mean_curve(idx));

    tt = t(idx);

    peak_time = tt(id);

    xline(peak_time,...
        '--',...
        'Color',colors(ci,:),...
        'HandleVisibility','off');

    peak_info(ci).condition = cond;
    peak_info(ci).peak = pk;
    peak_info(ci).time = peak_time;
    peak_info(ci).N = Nsub;

    fprintf('%s  Peak = %.2f%%   Time = %.3fs\n',...
        cond,...
        pk,...
        peak_time);

end

%% ====================================================
xline(0,'--k','Stimulus','HandleVisibility','off');
yline(0,'--k','HandleVisibility','off');

xlabel('Time (s)','fontsize',18);

ylabel('HFBA change (%)','fontsize',18);

title(sprintf('%s HFBA',roi),...
    'fontsize',20,...
    'fontweight','bold');

legend('location','northwest',...
    'fontsize',13,...
    'box','off');

set(gca,...
    'fontsize',16,...
    'linewidth',1.2,...
    'tickdir','out');

xlim([-0.5 1.5]);

box off;

%% ====================================================
fprintf('\n================ Peak Summary ================\n');

for i=1:length(peak_info)

    fprintf('%-8s  N=%2d  Peak=%6.2f%%  Time=%6.3fs\n',...
        peak_info(i).condition,...
        peak_info(i).N,...
        peak_info(i).peak,...
        peak_info(i).time);

end