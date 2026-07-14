clc;
clear all;
wjm=[57,58,68,78,84,85,70,72,74,75];%4+6
% load('Coo1_wjm.mat')
% load('Coo2_wjm.mat')
% load('Com_wjm.mat')
% load('Com_fl.mat')
% load('Coo1_fl.mat')
% load('Coo2_fl.mat')
path_1 = 'F:\SEEG临时导出数据\epoch\';
path_2 = '';

roi_1 = [57];
roi_2 = [55];

con_1 = importdata(strcat(path_1, 'sub_1_wjm_500_dislike_epoch_0_0.mat'));
band_width = [0.15,40];
[t_num, chan_num, ntrials] = size(con_1);
%% Parameters
%ntrials   = 40;     % number of trials                               %%%一次实验有多少trial
nobs      = t_num;   % number of observations per trial   should consider pre-stimulus e.g. nobs = task_t * fs.
nperms    = 100;    % number of permutations for permutation test
regmode   = 'OLS';  % VAR model estimation regression mode ('OLS', 'LWR' or empty for default)
icregmode = 'LWR';  % information criteria regression mode ('OLS', 'LWR' or empty for default)

morder    = 'AIC';  % model order to use ('actual', 'AIC', 'BIC' or supplied numerical value)
momax     = 10;     % maximum model order for model order estimation                          %%%%这个就是修改模型拟合，类似于线性大小，越大时间越久，越小可能模拟的模型不是很对

acmaxlags = t_num/2;   % maximum autocovariance lags (empty for automatic calculation)             %%%%%%这个跟后面的一些计算有关，该太小会有点计算问题，导致计算不出，太大，计算时间会变成长

tstat     = '';     % statistical test for MVGC:  'F' for Granger's F-test (default) or 'chi2' for Geweke's chi2 test
alpha     = 0.05;   % significance level for significance test
mhtc      = 'FDR';  % multiple hypothesis test correction (see routine 'significance')

fs        = 500;    % sample rate (Hz)                                               
fres      = [];     % frequency resolution (empty for automatic calculation)
bsize     = [];     % permutation test block size: empty for automatic (uses model order)
n_fres    = 500/2;  %Nyquist frequency

alpha     = 0.05;    %significance level

seed      = 0;      % random seed (0 for unseeded)
nvars     = 2;      % number of variables

%% Generate   test data
 for i=1:1:length(roi_1)        %代表两个数据的电极位置，这是第一个下面Coo2_wjm(i,:,k)
    for j=1:1:length(roi_2)   %这是第二个，下面Coo2_wjm(j,:,k)，跟之前处理数据的时候选取的电位有关
       % for k=1:1:ntrials  %%%理论上只算一次trial可行，但是我们还是计算多次，红色的先是取平均，蓝色是一次又一次计算然后在图片上叠加了
       x_1 = pagetranspose(con_1(:,roi_1(i),:));
        x_2 = pagetranspose(con_1(:,roi_2(j),:));
        X = [x_1; x_2];
        %X=[con_1(:,roi_1(i),:)';con_1(:,roi_2(j),:)']; 
              %% Model order estimation
            % Calculate information criteria up to specified maximum model order.
            [AIC,BIC,moAIC,moBIC] = tsdata_to_infocrit(X,momax,icregmode);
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
            
               %% VAR model estimation
            % Estimate VAR model of selected order from data.
            [A,SIG] = tsdata_to_var(X,morder,regmode);
           if isbad(A)
                disp('VAR estimation failed, Skip trial');
                continue;
           end
           %% Autocovariance calculation
            [G,info] = var_to_autocov(A,SIG,acmaxlags);
            if info.error
                disp('bad VAR, Skip trial');
                continue;
            end
           %% Granger causality calculation: frequency domain
            f = autocov_to_spwcgc(G);  
            [~, ~, fres] = size(f);
            %f=abs(f);
            assert(~isbad(f,false),'spectral GC calculation failed, Skip trial');
            
            pval_t = mvgc_pval(f,morder,nobs,ntrials,1,1,0,tstat);
            sig_t  = significance(pval_t,alpha,mhtc);
            [FTUP,FTLO] = mvgc_confint(alpha,f,morder,nobs,ntrials,1,1,nvars-2,tstat); %%confidence interval from sample MVGC e.g. real data
%            FTCRIT = mvgc_cval(alpha,morder,nobs,ntrials,1,1,nvars-2,tstat);
            %%  Permutation test
            FNULL = permtest_tsdata_to_spwcgc(X,morder,fres - 1, bsize,nperms,regmode,acmaxlags);
%            pval_p = empirical_pval(f,FNULL);
 %           sig_p  = significance(pval_p,alpha,mhtc);
            
            
            %% Bootstrap  test
            ptic('\n*** bootstrap_tsdata_to_pwcgc\n');
%            FSAMP = bootstrap_tsdata_to_pwcgc(X,morder,100);
            ptoc('*** bootstrap_tsdata_to_pwcgc took ',[],1);
            [FSUP,FSLO] = empirical_confint(alpha,FSAMP); %confidence interval from estimated NULL-distribution model e.g. generated data
            
            % Plot spectral causal graph.
            %F = smvgc_to_mvgc(f, [0.15, 40]./n_fres);
            figure(1);            %%%%%%%%%%主要的输出图片的地方的
            color='b';
            linewidth=1;
            plot_spw_1(f,fs,color,linewidth, band_width);  
            plot_spw_1(FSUP,fs,'r',linewidth, band_width);  
            ye1_naodao1{i,j,k}=f; 
            if k==1
                sumf=f;
            else
                if size(sumf,3)<size(f,3)
                   dim=size(sumf,3);
                else
                   dim=size(f,3);
                end
                sumf=sumf(:,:,1:dim)+f(:,:,1:dim);
            end
            
        %end
        meanf=sumf/ntrials;
        color='r';
        linewidth=3;
        plot_spw_1(meanf,fs,color,linewidth, band_width);                                                                                                                 
        saveas(1,['C:\Users\muyi\Desktop\合作竞争实验数据\result\coo2\',strcat('ye1_naodoa1_',num2str(wjm(i)),'_',num2str(wjm(j))),'.jpg']);
        clf;
    end
end
save("result\coo2\ye1_naodao1","ye1_naodao1");
%%%归一化函数， 没用到，之前调试用的
function [Samples2]=normalize(Samples)
[M,N] = size(Samples);

Samples2 = zeros(M,N); %初始化Samples2数组（M*N）
for i=1:M
    allAtr = Samples(i,:);
    STD = std(allAtr);    % 求标准差
    MEAN = mean(allAtr);  % 求均值
    x = (allAtr-MEAN)/STD;
    Samples2(i,:)=x;
end
end
%%%图片输出函数

             