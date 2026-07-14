function [output, timeline, params, opt, stats5c] = setupComputationalModel_ColorRating(xlsx_name)



    
    scriptDir = fileparts(mfilename('fullpath'));
    if nargin < 1 || isempty(xlsx_name)
        xlsx_name = 'my_trials.xlsx';
    end
    xlsx_path = fullfile(scriptDir, xlsx_name);
    if ~exist(xlsx_path, 'file')
        error('找不到 Excel：%s（请放在 ComputationalModel 目录下）', xlsx_path);
    end

    
    repoRoot = fileparts(scriptDir);
    addpath(genpath(repoRoot));

    
    params = modelParameters;

    
    Traw = readtable(xlsx_path, 'ReadVariableNames', false);
    if width(Traw) < 2
        error('Excel 至少2列：[color_id, rating]');
    end
    ncol = min(width(Traw), 4);
    Traw = Traw(:, 1:ncol);
    varNames = {'color_id','rating','stim_dur_ms','blank_dur_ms'};
    Traw.Properties.VariableNames = varNames(1:ncol);

    Traw.color_id = double(Traw.color_id);
    Traw.rating   = double(Traw.rating);
    if any(~isfinite(Traw.color_id)) || any(~isfinite(Traw.rating))
        error('color_id 或 rating 存在 NaN/非数值，请先清理。');
    end

    nTrials = height(Traw);

    
    rating_min = min(Traw.rating);
    rating_max = max(Traw.rating);
    if rating_max == rating_min
        error('rating 全相同（%g），无法映射 like/dislike。', rating_min);
    end

    
    opt = struct();
    opt.rating_min = rating_min;
    opt.rating_max = rating_max;

    
    opt.bias_map  = 'signed';
    opt.bias_mode = 'direct';

    
    opt.blank_input_scale = 1.0;
    opt.blank_bias_mode   = 'carry';

    
    timeline = buildColorRatingTimeline(Traw, params, opt);
    params.nTimesteps = timeline.nTimesteps;

    
    output = runComputationalModel_ColorRating(params, timeline);

    
    figDir = fullfile(scriptDir,'Figures');
    if ~exist(figDir,'dir'); mkdir(figDir); end

    
    Figure5B_ColorRating(output, timeline);

    fprintf('\n完成：Fig5B 已生成。\n');
    fprintf('Trials=%d, rating=[%g,%g], bias_map=%s, blank_input_scale=%.2f\n', ...
        nTrials, rating_min, rating_max, opt.bias_map, opt.blank_input_scale);

    
    stats5c = [];
    
    
    matPath = fullfile(figDir, 'ModelRun_OutputTimeline.mat');
    save(matPath, 'output', 'timeline', 'params', 'opt', 'stats5c', '-v7.3');
    fprintf('Saved model run to: %s\n', matPath);

    
    
    outDir = fullfile(pwd,'Figures');
    if ~exist(outDir,'dir'); mkdir(outDir); end
    
    paramsLong = modelParameters('longStats');
    
    [preferredPercepts, nonPreferredPercepts, meta] = runComputationalModel_LongStats( ...
        paramsLong, 'progressEvery', 2e5, 'maxPercepts', inf);
    
    disp(meta);
    
    
    Figure5C_LongStats(preferredPercepts, nonPreferredPercepts, paramsLong.euler.dt, outDir);
    
    ax = gca;
    xl = ax.XLabel.String;
    if contains(lower(string(xl)),'ms')
        xlim(ax, [0 12000]);   
    else
        xlim(ax, [0 12]);      
    end

    
    tag = sprintf('steps_%g', paramsLong.nTimesteps);
    fig5c_png = fullfile(outDir, ['Figure5C_LongStats_' tag '.png']);
    fig5c_fig = fullfile(outDir, ['Figure5C_LongStats_' tag '.fig']);
    try
        exportgraphics(gcf, fig5c_png, 'Resolution', 300);
    catch
        print(gcf, '-dpng', '-r300', fig5c_png);
    end
    saveas(gcf, fig5c_fig);
    
    
    Figure5D_LongStats(preferredPercepts, nonPreferredPercepts, outDir);
    
    tag = sprintf('steps_%g', paramsLong.nTimesteps);
    fig5d_png = fullfile(outDir, ['Figure5D_LongStats_' tag '.png']);
    fig5d_fig = fullfile(outDir, ['Figure5D_LongStats_' tag '.fig']);
    try
        exportgraphics(gcf, fig5d_png, 'Resolution', 300);
    catch
        print(gcf, '-dpng', '-r300', fig5d_png);
    end
    saveas(gcf, fig5d_fig);
    
    fprintf('Saved 5C/5D extra files to: %s\n', outDir);



end
