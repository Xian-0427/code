%% =====================================================================
% Step 4 — Group-level PLV(t) 平均曲线 (Fig.4A 风格)
% 输入：Step2 小波 PLV 输出（每被试 3 条 PLV_t）
% 输出：like / neutral / dislike 平均 ± SEM 时间序列
% =====================================================================

clear; clc;

%% ===== 路径 =====
root_in  = 'D:\颜色审美\PLV\bestChannel_sliding_wavelet\'; 
save_dir = 'D:\颜色审美\PLV\Group_Fig4A\';
if ~exist(save_dir,'dir'); mkdir(save_dir); end

%% ===== 被试列表 =====
subjects = {'PT005','PT009','PT011','PT014','PT015','PT019','PT028','PT037','PT043',...
            'PT044','PT046','PT051','PT052','PT053','PT054','PT059'};

conds   = {'like','neutral','dislike'};
colors  = {[0.2 0.4 0.8], [0.4 0.4 0.4], [0.8 0.2 0.2]};  % 蓝 灰 红
labels  = {'喜欢','中性','不喜欢'};

%% =====================================================================
%            Step 1 — 聚合所有被试的 PLV_t
% =====================================================================

% 三个 cell，每个条件存若干被试的 PLV_t：
PLV_grp = {[], [], []};   

time_vec = [];

for si = 1:numel(subjects)

    sub = subjects{si};

    for ci = 1:3
    
        cond = conds{ci};
        file = fullfile(root_in, sprintf('%s_%s_PLV_wavelet.mat', sub, cond));
        
        if ~exist(file,'file')
            fprintf('⚠ %s-%s 缺失\n', sub, cond);
            continue;
        end
        
        S = load(file);
        
        if isempty(time_vec)
            time_vec = S.out.time;     % 所有被试共用同一时间轴
        end
        
        PLV_grp{ci} = [PLV_grp{ci}; S.out.PLV_t];
    end
end

%% =====================================================================
%        Step 2 — 计算 mean ± SEM
% =====================================================================

mean_curve = cell(1,3);
sem_curve  = cell(1,3);

for ci = 1:3
    data = PLV_grp{ci};    % size: [subjects × time]

    mean_curve{ci} = mean(data,1);
    sem_curve{ci}  = std(data,0,1) ./ sqrt(size(data,1)); 
end

%% =====================================================================
%        Step 3 — Group-level Fig.4A 绘图
% =====================================================================

figure('Color','w','Position',[200 200 950 420]); hold on;

for ci = 1:3

    mu  = mean_curve{ci};
    sem = sem_curve{ci};

    % 阴影区（SEM）
    fill([time_vec fliplr(time_vec)], ...
         [mu-sem fliplr(mu+sem)], ...
         colors{ci}, ...
         'FaceAlpha', 0.20, 'EdgeColor','none');

    % 平均曲线
    plot(time_vec, mu, 'Color', colors{ci}, 'LineWidth', 3);
end

xline(0,'--k','LineWidth',1.5);
xlabel('时间 (s)', 'FontSize', 14);
ylabel('PLV (1–20 Hz)', 'FontSize', 14);

title('Group-level PLV（杏仁核 ↔ 缘上回）', 'FontSize', 16, 'FontWeight','bold');
legend(labels, 'FontSize', 13, 'Location', 'northwest');

xlim([-0.5 1.5])
ylim([0 1])
grid on;

saveas(gcf, fullfile(save_dir, 'Group_PLV_Fig4A.png'));
fprintf('\n🎯 Group-level Fig.4A 已输出：%s\n', save_dir);