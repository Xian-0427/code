function stats = Figure5C_ColorRating(output, timeline, mode)







    if nargin < 3 || isempty(mode)
        mode = 'paper';
    end

    
    if isfield(timeline,'dt_ms') && ~isempty(timeline.dt_ms)
        dt_sec = double(timeline.dt_ms) / 1000;
    elseif isfield(timeline,'dt') && ~isempty(timeline.dt)
        dtv = double(timeline.dt);
        
        if dtv > 0.05
            dt_sec = dtv / 1000;
        else
            dt_sec = dtv;
        end
    else
        dt_sec = 0.001; 
    end
    if ~isfinite(dt_sec) || dt_sec <= 0
        dt_sec = 0.001;
    end

    
    R = output.conceptLayer.rate;

    if isfield(R,'preferred') && isfield(R,'nonpreferred')
        C_pref = R.preferred(:);
        C_non  = R.nonpreferred(:);
    else
        error('output.conceptLayer.rate 里找不到 preferred/nonpreferred 字段。');
    end

    nT = min(numel(C_pref), numel(C_non));
    C_pref = C_pref(1:nT);
    C_non  = C_non(1:nT);

    
    switch lower(mode)
        case 'paper'
            like_rate    = C_pref;
            dislike_rate = C_non;

        case 'like_dislike'
            if ~isfield(timeline,'bias_pref_ts')
                error('timeline 缺少 bias_pref_ts，无法 like/dislike 重映射。');
            end
            b = timeline.bias_pref_ts(:);
            b = b(1:min(numel(b),nT));

            like_rate    = nan(nT,1);
            dislike_rate = nan(nT,1);

            likeMask = (b >= 0); 
            like_rate(likeMask)       = C_pref(likeMask);
            dislike_rate(likeMask)    = C_non(likeMask);

            like_rate(~likeMask)      = C_non(~likeMask);
            dislike_rate(~likeMask)   = C_pref(~likeMask);

        otherwise
            error('未知 mode=%s（paper / like_dislike）', mode);
    end

    
    
    state = (like_rate > dislike_rate);

    
    tie = (like_rate == dislike_rate);
    for t = 2:nT
        if tie(t)
            state(t) = state(t-1);
        end
    end
    if tie(1)
        state(1) = state(find(~tie,1,'first'));
        if isempty(state(1)); state(1)=1; end
    end

    
    burn_in_sec = 2.0;
    burn_in_idx = max(1, floor(burn_in_sec / dt_sec) + 1);
    state(1:burn_in_idx-1) = state(burn_in_idx);

    
    cut = false(nT,1);
    cut(1) = true;
    cut(2:end) = (state(2:end) ~= state(1:end-1));

    segStart = find(cut);
    segEnd = [segStart(2:end)-1; nT];

    segDurSec = (segEnd - segStart + 1) * dt_sec;
    segVal    = state(segStart);

    likeDurSec    = segDurSec(segVal==1);
    dislikeDurSec = segDurSec(segVal==0);

    
    binWidth = 0.1;
    maxSec   = 10;
    edges = 0:binWidth:(maxSec + binWidth);
    centers = edges(1:end-1) + binWidth/2;

    cLike = histcounts(likeDurSec, edges);
    cDis  = histcounts(dislikeDurSec, edges);

    pLike = 100 * cLike / max(1,sum(cLike));
    pDis  = 100 * cDis  / max(1,sum(cDis ));

    
    likeColor = [51 204 0]/255;
    disColor  = [204 0 161]/255;

    figure('Color','w');
    bar(centers, pLike, 1.0, 'FaceColor','none', 'EdgeColor', likeColor, 'LineWidth', 1.2); hold on;
    bar(centers, pDis,  1.0, 'FaceColor','none', 'EdgeColor', disColor,  'LineWidth', 1.2);

    xlim([0 maxSec]);
    ylim([0 15]);
    axis square;
    box off;
    xlabel('Duration (Seconds)');
    ylabel('% percepts');
    legend({'Preferred','Non-Preferred'}, 'Location','northeast');

    
    here = fileparts(mfilename('fullpath'));
    figDir = fullfile(here,'Figures');
    if ~exist(figDir,'dir'); mkdir(figDir); end
    outPng = fullfile(figDir, 'Figure5C_ColorRating.png');
    print(gcf,'-dpng','-r300', outPng);

    
    fracLikeOver = mean(likeDurSec > maxSec);
    fracDisOver  = mean(dislikeDurSec > maxSec);

    fprintf('\n[Fig5C] dt_sec=%.6f, nT=%d\n', dt_sec, nT);
    fprintf('[Fig5C] like segments=%d,  dislike segments=%d\n', numel(likeDurSec), numel(dislikeDurSec));
    fprintf('[Fig5C] like  dur: min=%.3f med=%.3f max=%.3f  (>%gs: %.1f%%)\n', ...
        min_or_nan(likeDurSec), median_or_nan(likeDurSec), max_or_nan(likeDurSec), maxSec, 100*fracLikeOver);
    fprintf('[Fig5C] dis   dur: min=%.3f med=%.3f max=%.3f  (>%gs: %.1f%%)\n', ...
        min_or_nan(dislikeDurSec), median_or_nan(dislikeDurSec), max_or_nan(dislikeDurSec), maxSec, 100*fracDisOver);
    fprintf('[Fig5C] saved: %s\n\n', outPng);

    
    stats = struct();
    stats.dt_sec = dt_sec;
    stats.likeDurSec = likeDurSec;
    stats.dislikeDurSec = dislikeDurSec;
    stats.centers = centers;
    stats.pLike = pLike;
    stats.pDis = pDis;
    stats.saved_png = outPng;
end

function v = min_or_nan(x), if isempty(x), v=nan; else, v=min(x); end, end
function v = max_or_nan(x), if isempty(x), v=nan; else, v=max(x); end, end
function v = median_or_nan(x), if isempty(x), v=nan; else, v=median(x); end, end
