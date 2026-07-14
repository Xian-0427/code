clear all;
clc;
path_1 = 'F:\SEEG临时导出数据\epoch\';
path_2 = '';

roi_1 = [57];
roi_2 = [55];

con_1 = importdata(strcat(path_1, 'sub_1_wjm_500_dislike_epoch_0_0.mat'));
band_width = [0.15,40];
[t_num, chan_num, ntrials] = size(con_1);


ntrials   = 10;      % number of trials
nobs      = t_num;    % number of observations per trial
fs        = 500;    % sample frequency
dnobs     = 0.3*fs;     % initial observations to discard per trial, e.g. pre-stimulus

regmode   = 'OLS';   % VAR model estimation regression mode ('OLS', 'LWR' or empty for default
icregmode = 'LWR';  % information criteria regression mode ('OLS', 'LWR' or empty for default)

ev        = 10;      % evaluate GC at every ev-th sample
wind      = 4;       % observation regression window size
morder    = 'AIC';  % model order to use ('actual', 'AIC', 'BIC' or supplied numerical value)
momax     = 10;     % maximum model order for model order estimation, model order (for real-world data should be estimated)

alpha     = 0.05;    % significance level for statistical tests
mhtc      = 'SIDAK'; % multiple hypothesis test correction (see routine 'significance')
fres      = [];     % frequency resolution (empty for automatic calculation)
n_fres    = 500/2;  %Nyquist frequency

seed      = 0;       % random seed (0 for unseeded)
 for i=1:1:length(roi_1)        %代表两个数据的电极位置，这是第一个下面Coo2_wjm(i,:,k)
    for j=1:1:length(roi_2)   %这是第二个，下面Coo2_wjm(j,:,k)，跟之前处理数据的时候选取的电位有关
        for k=1:1:ntrials  %%%理论上只算一次trial可行，但是我们还是计算多次，红色的先是取平均，蓝色是一次又一次计算然后在图片上叠加了
            X=[con_1(:,roi_1(i),k)';con_1(:,roi_2(j),k)']; 

            [AIC,BIC,moAIC,moBIC] = tsdata_to_infocrit(X,momax,icregmode);

            % loop through evaluation points
            amo = 40; % actual model order
               if     strcmpi(morder,'actual')
                            morder = amo;
            %                 fprintf('\nusing actual model order = %d\n',morder);
               elseif strcmpi(morder,'AIC')
                            morder = moAIC;
            %                 fprintf('\nusing AIC best model order = %d\n',morder);
               elseif strcmpi(morder,'BIC')
                            morder = moBIC;
            %                 fprintf('\nusing BIC best model order = %d\n',morder);
               else
            %                 fprintf('\nusing specified model order = %d\n',morder);
               end
wnobs = morder+wind;   % number of observations in "vertical slice"
ek    = wnobs:ev:nobs; % GC evaluation points
enobs = length(ek);    % number of GC evaluations

F12 = nan(enobs,1);
F21 = nan(enobs,1);


for e = 1:enobs
    j = ek(e);
    fprintf('window %d of %d at time = %d',e,enobs,j);

    [A,SIG] = tsdata_to_var(X(:,j-wnobs+1:j,:),morder,regmode);
    if isbad(A)
        fprintf(2,' *** skipping - VAR estimation failed\n');
        continue
    end

    [G,info] = var_to_autocov(A,SIG);
    if info.error || length(G)>10000
        fprintf(2,' *** skipping - bad VAR (%s)\n',info.errmsg);
        continue
    end
    if info.aclags < info.acminlags % warn if number of autocov lags is too small (not a show-stopper)
        fprintf(2,' *** WARNING: minimum %d lags required (decay factor = %e)',info.acminlags,realpow(info.rho,info.aclags));
    end

    FF = autocov_to_pwcgc(G);
    if isbad(FF,false)
        fprintf(2,' *** skipping - GC calculation failed\n');
        continue
    end

    F12(e) = FF(1,2); % estimated GC 2 -> 1 (significant)
    F21(e) = FF(2,1); % estimated GC 1 -> 2 (non-significant)

    fprintf('\n');
end

% theoretical GC 2 -> 1

%D = 1+b^2 + c(ek).^2;
%F12T = log((D + sqrt(D.^2 - 4*b^2))/2)';

% critical GC value at significance alpha, corrected for multiple hypotheses

nhyp = 2; % number of hypotheses (i.e. 2 -> 1 and 1 -> 2)
switch upper(mhtc)
    case 'NONE',       alpha1 = alpha;
    case 'BONFERRONI', alpha1 = alpha/nhyp;
    case 'SIDAK',      alpha1 = 1-realpow(1-alpha,1/nhyp);
    otherwise, error('unhandled correction method ''%s''',mhtc);
end

Fc = mvgc_cval(alpha1,morder,wnobs,ntrials,1,1,nvars-2);

% plot GCs

subplot(3,1,3);
plot(ek',[F12T F12]);
xlim(xrange);
line(xrange,[Fc Fc],'Color','r'); % critical significance value
legend('theoretical','estimated','cval');
title('variable 2 -> variable 1 causality');
xlabel('time');
        end
    end
 end