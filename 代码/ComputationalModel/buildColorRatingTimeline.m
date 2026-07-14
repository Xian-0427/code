function timeline = buildColorRatingTimeline(trials, params, opt)













    if nargin < 3 || isempty(opt)
        opt = struct();
    end

    
    if ~isfield(opt, 'default_stim_dur_ms');  opt.default_stim_dur_ms  = 2000; end
    if ~isfield(opt, 'default_blank_dur_ms'); opt.default_blank_dur_ms = 1000; end
    if ~isfield(opt, 'bias_mode');            opt.bias_mode = 'learn_from_first'; end
    if ~isfield(opt, 'bias_map');             opt.bias_map  = 'magnitude'; end  
    if ~isfield(opt, 'blank_input_scale');    opt.blank_input_scale = 0.3; end 
    if ~isfield(opt, 'blank_bias_mode');      opt.blank_bias_mode = 'carry'; end 
    if ~isfield(opt, 'rating_min');           opt.rating_min = []; end
    if ~isfield(opt, 'rating_max');           opt.rating_max = []; end

    
    if isfield(params, 'euler') && isfield(params.euler, 'dt')
        dt_ms = double(params.euler.dt);
    else
        dt_ms = 1;
    end
    if ~isfinite(dt_ms) || dt_ms <= 0, dt_ms = 1; end

    
    vn = trials.Properties.VariableNames;
    if ~ismember('color_id', vn) || ~ismember('rating', vn)
        error('trials 表必须包含列: color_id, rating');
    end

    nTrials  = height(trials);
    color_id = double(trials.color_id);
    rating   = double(trials.rating);

    
    if ismember('stim_dur_ms', vn)
        stim_dur_ms = double(trials.stim_dur_ms);
        stim_dur_ms(~isfinite(stim_dur_ms) | stim_dur_ms<=0) = opt.default_stim_dur_ms;
    else
        stim_dur_ms = opt.default_stim_dur_ms * ones(nTrials, 1);
    end

    if ismember('blank_dur_ms', vn)
        blank_dur_ms = double(trials.blank_dur_ms);
        blank_dur_ms(~isfinite(blank_dur_ms) | blank_dur_ms<0) = opt.default_blank_dur_ms;
    else
        blank_dur_ms = opt.default_blank_dur_ms * ones(nTrials, 1);
    end

    stim_steps  = max(1, round(stim_dur_ms  / dt_ms));
    blank_steps = max(0, round(blank_dur_ms / dt_ms));

    
    if isempty(opt.rating_min); rmin = min(rating); else; rmin = opt.rating_min; end
    if isempty(opt.rating_max); rmax = max(rating); else; rmax = opt.rating_max; end
    if rmax == rmin
        error('rating 的最小值等于最大值（%g），无法归一化。', rmin);
    end
    rating_norm = (rating - rmin) ./ (rmax - rmin);
    rating_norm = max(0, min(1, rating_norm));

    
    bmax = 0.3;
    if isfield(params, 'priorLayer') && isfield(params.priorLayer, 'bias') && isfield(params.priorLayer.bias, 'preferred')
        bmax = double(params.priorLayer.bias.preferred);
    end

    
    switch lower(opt.bias_map)
        case 'signed'
            bias_from_rating = bmax * (2 * rating_norm - 1);   
        case 'magnitude'
            bias_from_rating = bmax * rating_norm;             
        otherwise
            error('未知 opt.bias_map: %s', opt.bias_map);
    end

    
    bias_trial = zeros(nTrials, 1);

    switch lower(opt.bias_mode)
        case 'direct'
            bias_trial = bias_from_rating;

        case 'learn_from_first'
            lastBiasMap = containers.Map('KeyType','double','ValueType','double');
            for i = 1:nTrials
                cid = double(color_id(i));
                if isKey(lastBiasMap, cid)
                    bias_trial(i) = lastBiasMap(cid); 
                else
                    bias_trial(i) = 0;                
                end
                lastBiasMap(cid) = bias_from_rating(i);
            end

        otherwise
            error('未知 opt.bias_mode: %s', opt.bias_mode);
    end

    
    input_amp = 0.8;
    if isfield(params, 'inputPreferred')
        input_amp = double(params.inputPreferred);
    end
    blank_amp = input_amp * double(opt.blank_input_scale);

    
    total_steps = sum(stim_steps + blank_steps);
    nTimesteps  = total_steps + 1;

    input_ts     = zeros(1, nTimesteps);
    bias_pref_ts = zeros(1, nTimesteps);
    bias_non_ts  = zeros(1, nTimesteps);

    trial_onset  = zeros(nTrials, 1);
    trial_offset = zeros(nTrials, 1);

    t = 1;
    for i = 1:nTrials
        trial_onset(i) = t;

        
        t1 = t + stim_steps(i) - 1;
        input_ts(t:t1)     = input_amp;
        bias_pref_ts(t:t1) = bias_trial(i);
        bias_non_ts(t:t1)  = -bias_trial(i);

        
        t2 = t1 + blank_steps(i);
        if t2 > t1
            input_ts(t1+1:t2) = blank_amp;

            if strcmpi(opt.blank_bias_mode, 'carry')
                bias_pref_ts(t1+1:t2) = bias_trial(i);
                bias_non_ts(t1+1:t2)  = -bias_trial(i);
            else
                bias_pref_ts(t1+1:t2) = 0;
                bias_non_ts(t1+1:t2)  = 0;
            end
        end

        trial_offset(i) = t2;
        t = t2 + 1;
    end

    timeline = struct();
    timeline.nTimesteps   = nTimesteps;
    timeline.dt_ms        = dt_ms;
    timeline.dt           = dt_ms; 
    timeline.input_ts     = input_ts;
    timeline.bias_pref_ts = bias_pref_ts;
    timeline.bias_non_ts  = bias_non_ts;
    timeline.trial_onset  = trial_onset;
    timeline.trial_offset = trial_offset;
end
