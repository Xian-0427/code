function Figure5B_ColorRating(output, timeline)



    likeColor     = [214 39 40] / 255; 
    dislikeColor  = [31 119 180] / 255;
    yRange = [0 1];

    
    if isfield(timeline, 'dt_ms') && ~isempty(timeline.dt_ms)
        dt_ms = double(timeline.dt_ms);
    elseif isfield(timeline, 'dt') && ~isempty(timeline.dt)
        dt_ms = double(timeline.dt);
    else
        dt_ms = 1;
    end
    if ~isfinite(dt_ms) || dt_ms<=0, dt_ms=1; end

    
    plotWindowSec = [28 40];
    t0 = max(1, floor(plotWindowSec(1)*1000/dt_ms) + 1);
    t1 = min(timeline.nTimesteps, floor(plotWindowSec(2)*1000/dt_ms) + 1);
    timesteps = t0:t1;
    time_s = (timesteps-1) * dt_ms / 1000;

    
    thisDir = fileparts(mfilename('fullpath'));
    figDir  = fullfile(thisDir, 'Figures');
    if ~exist(figDir,'dir'); mkdir(figDir); end
    outPng = fullfile(figDir, 'Figure5B_ColorRating.png');

    
    
    P.prior_rate_pref  = output.priorLayer.rate.preferred(timesteps);
    P.prior_rate_non   = output.priorLayer.rate.nonpreferred(timesteps);
    P.prior_pe_pref    = output.priorLayer.predictionError.preferred(timesteps);
    P.prior_pe_non     = output.priorLayer.predictionError.nonpreferred(timesteps);

    P.conc_rate_pref   = output.conceptLayer.rate.preferred(timesteps);
    P.conc_rate_non    = output.conceptLayer.rate.nonpreferred(timesteps);
    P.conc_pe_pref     = output.conceptLayer.predictionError.preferred(timesteps);
    P.conc_pe_non      = output.conceptLayer.predictionError.nonpreferred(timesteps);

    P.sens_rate_pref   = output.sensoryLayer.rate.preferred(timesteps);
    P.sens_rate_non    = output.sensoryLayer.rate.nonpreferred(timesteps);

    
    
    
    if ~isfield(timeline, 'bias_pref_ts')
        error('timeline 里缺少 bias_pref_ts，无法进行 like/dislike 重映射。');
    end
    b = timeline.bias_pref_ts(timesteps);
    likeMask = (b > 0);

    A.prior_rate_like = nan(size(b)); A.prior_rate_dis = nan(size(b));
    A.prior_pe_like   = nan(size(b)); A.prior_pe_dis   = nan(size(b));
    A.conc_rate_like  = nan(size(b)); A.conc_rate_dis  = nan(size(b));
    A.conc_pe_like    = nan(size(b)); A.conc_pe_dis    = nan(size(b));
    A.sens_rate_like  = nan(size(b)); A.sens_rate_dis  = nan(size(b));

    
    A.prior_rate_like(likeMask) = P.prior_rate_pref(likeMask);
    A.prior_rate_dis(likeMask)  = P.prior_rate_non(likeMask);
    A.prior_pe_like(likeMask)   = P.prior_pe_pref(likeMask);
    A.prior_pe_dis(likeMask)    = P.prior_pe_non(likeMask);

    A.conc_rate_like(likeMask)  = P.conc_rate_pref(likeMask);
    A.conc_rate_dis(likeMask)   = P.conc_rate_non(likeMask);
    A.conc_pe_like(likeMask)    = P.conc_pe_pref(likeMask);
    A.conc_pe_dis(likeMask)     = P.conc_pe_non(likeMask);

    A.sens_rate_like(likeMask)  = P.sens_rate_pref(likeMask);
    A.sens_rate_dis(likeMask)   = P.sens_rate_non(likeMask);

    
    inv = ~likeMask;
    A.prior_rate_like(inv) = P.prior_rate_non(inv);
    A.prior_rate_dis(inv)  = P.prior_rate_pref(inv);
    A.prior_pe_like(inv)   = P.prior_pe_non(inv);
    A.prior_pe_dis(inv)    = P.prior_pe_pref(inv);

    A.conc_rate_like(inv)  = P.conc_rate_non(inv);
    A.conc_rate_dis(inv)   = P.conc_rate_pref(inv);
    A.conc_pe_like(inv)    = P.conc_pe_non(inv);
    A.conc_pe_dis(inv)     = P.conc_pe_pref(inv);

    A.sens_rate_like(inv)  = P.sens_rate_non(inv);
    A.sens_rate_dis(inv)   = P.sens_rate_pref(inv);

    legendLike = 'like';
    legendDis  = 'dislike';

    
    figure('Color','w');

    h(1) = subplot(5,1,1);
    plot(time_s, A.prior_rate_like, 'color', likeColor); hold on
    plot(time_s, A.prior_rate_dis,  'color', dislikeColor);
    ylim(yRange); title('Prior Layer Rate'); ylabel('Rate'); set(gca,'xticklabel',[]); box off

    h(2) = subplot(5,1,2);
    plot(time_s, A.prior_pe_like, 'color', likeColor); hold on
    plot(time_s, A.prior_pe_dis,  'color', dislikeColor);
    ylim(yRange); title('Prior Layer Prediction Error'); ylabel('Prediction Error'); set(gca,'xticklabel',[]); box off

    h(3) = subplot(5,1,3);
    plot(time_s, A.conc_rate_like, 'color', likeColor); hold on
    plot(time_s, A.conc_rate_dis,  'color', dislikeColor);
    ylim(yRange); title('Concept Layer Rates'); ylabel('Rate'); set(gca,'xticklabel',[]); box off

    h(4) = subplot(5,1,4);
    plot(time_s, A.conc_pe_like, 'color', likeColor); hold on
    plot(time_s, A.conc_pe_dis,  'color', dislikeColor);
    ylim(yRange); title('Concept Layer Prediction Error'); ylabel('Prediction Error'); set(gca,'xticklabel',[]); box off

    h(5) = subplot(5,1,5);
    plot(time_s, A.sens_rate_like, 'color', likeColor); hold on
    plot(time_s, A.sens_rate_dis,  'color', dislikeColor);
    ylim(yRange); title('Sensory Layer Rates'); ylabel('Rate');  box off
    
    
    
    set(gca, 'XTick', []); 
    

    linkaxes(h,'x');
    set(gcf,'Position',[80 120 1650 720]);

    
    legend(h(1), {legendLike, legendDis}, 'Location', 'northeast');

    print(gcf, outPng, '-dpng', '-r300');
    fprintf('Saved figure to: %s\n', outPng);
end
