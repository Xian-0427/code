function [preferred, nonPreferred, meta] = runComputationalModel_LongStats(params, varargin)













p = inputParser;
p.addParameter('nTimesteps',      [], @(x) isempty(x) || (isscalar(x) && x > 10));
p.addParameter('minimumTime',     [], @(x) isempty(x) || (isscalar(x) && x >= 0));
p.addParameter('progressEvery',   5e6, @(x) isscalar(x) && x >= 0);
p.addParameter('maxPercepts',     inf, @(x) isscalar(x) && x > 0);
p.addParameter('storeLastPercept', false, @(x) islogical(x) && isscalar(x));
p.parse(varargin{:});
opt = p.Results;

if isempty(opt.nTimesteps),  opt.nTimesteps  = params.nTimesteps;  end
if isempty(opt.minimumTime), opt.minimumTime = params.minimumTime; end

nT   = round(opt.nTimesteps);
burn = round(opt.minimumTime);


reqFields = {'euler','stepFunction','noise','adaptation',...
             'priorLayer','conceptLayer','sensoryLayer',...
             'predictionErrorWeight_delta','topDownPredictionWeight_eta','topDownPriorWeight_eta',...
             'beta_mutualInhibitionWeight','predictionErrorWeight_PriorLayer'};
for i = 1:numel(reqFields)
    if ~isfield(params, reqFields{i})
        error('params missing field: %s', reqFields{i});
    end
end
if ~isfield(params.euler,'dt'), error('params.euler.dt missing'); end
dt = params.euler.dt; 

if ~isfield(params,'randomSeed'), params.randomSeed = 1982; end
rng(params.randomSeed);



sP = 0; sN = 0;   
cP = 0; cN = 0;   
pP = 0; pN = 0;   


sA_P = 0; sA_N = 0;
cA_P = 0; cA_N = 0;
pA_P = 0; pA_N = 0;


nsP = 0; nsN = 0;  
ncP = 0; ncN = 0;  
npP = 0; npN = 0;  


cap = 20000;
preferred.startPreferred = zeros(cap,1);
preferred.endPreferred   = zeros(cap,1);
preferred.bottomUpPrior_Concept   = zeros(cap,1);
preferred.topDownPrior_Concept    = zeros(cap,1);
preferred.bottomUpConcept_Sensory = zeros(cap,1);
preferred.topDownConcept_Sensory  = zeros(cap,1);

nonPreferred.startNonPreferred = zeros(cap,1);
nonPreferred.endNonPreferred   = zeros(cap,1);
nonPreferred.bottomUpPrior_Concept   = zeros(cap,1);
nonPreferred.topDownPrior_Concept    = zeros(cap,1);
nonPreferred.bottomUpConcept_Sensory = zeros(cap,1);
nonPreferred.topDownConcept_Sensory  = zeros(cap,1);

nPref = 0;
nNon  = 0;


tracking = false;
segStatePref = true; 
segStart = burn + 1;


segCount = 0;
acc_BU_Prior = 0;
acc_TD_Prior = 0;
acc_BU_Concept = 0;
acc_TD_Concept = 0;


for t = 1:nT

    
    
    
    inP = params.inputPreferred;
    inN = params.inputNonPreferred;
    peS_P = max(0, params.predictionErrorWeight_delta * (inP - sP));
    peS_N = max(0, params.predictionErrorWeight_delta * (inN - sN));

    peC_P = max(0, params.predictionErrorWeight_delta * (sP - cP));
    peC_N = max(0, params.predictionErrorWeight_delta * (sN - cN));

    peP_P = max(0, params.predictionErrorWeight_PriorLayer * (cP - pP));
    peP_N = max(0, params.predictionErrorWeight_PriorLayer * (cN - pN));

    
    tdS_P = params.topDownPredictionWeight_eta * cP;
    tdS_N = params.topDownPredictionWeight_eta * cN;

    tdC_P = params.topDownPriorWeight_eta * pP;
    tdC_N = params.topDownPriorWeight_eta * pN;

    
    curPref = (cP >= cN); 

    
    if t == burn + 1
        tracking = true;
        segStatePref = curPref;
        segStart = t;

        
        segCount = 0;
        acc_BU_Prior = 0; acc_TD_Prior = 0; acc_BU_Concept = 0; acc_TD_Concept = 0;
    end

    
    if tracking && t >= burn + 1
        if curPref == segStatePref
            segCount = segCount + 1;
            acc_BU_Prior   = acc_BU_Prior   + (peP_P + peP_N);
            acc_TD_Prior   = acc_TD_Prior   + (tdC_P + tdC_N);
            acc_BU_Concept = acc_BU_Concept + (peC_P + peC_N);
            acc_TD_Concept = acc_TD_Concept + (tdS_P + tdS_N);
        else
            
            if segCount > 0
                if segStatePref
                    nPref = nPref + 1;
                    if nPref > cap
                        [preferred, nonPreferred, cap] = growBuffers(preferred, nonPreferred, cap);
                    end
                    preferred.startPreferred(nPref) = segStart;
                    preferred.endPreferred(nPref)   = t-1;
                    preferred.bottomUpPrior_Concept(nPref)   = acc_BU_Prior / segCount;
                    preferred.topDownPrior_Concept(nPref)    = acc_TD_Prior / segCount;
                    preferred.bottomUpConcept_Sensory(nPref) = acc_BU_Concept / segCount;
                    preferred.topDownConcept_Sensory(nPref)  = acc_TD_Concept / segCount;
                else
                    nNon = nNon + 1;
                    if nNon > cap
                        [preferred, nonPreferred, cap] = growBuffers(preferred, nonPreferred, cap);
                    end
                    nonPreferred.startNonPreferred(nNon) = segStart;
                    nonPreferred.endNonPreferred(nNon)   = t-1;
                    nonPreferred.bottomUpPrior_Concept(nNon)   = acc_BU_Prior / segCount;
                    nonPreferred.topDownPrior_Concept(nNon)    = acc_TD_Prior / segCount;
                    nonPreferred.bottomUpConcept_Sensory(nNon) = acc_BU_Concept / segCount;
                    nonPreferred.topDownConcept_Sensory(nNon)  = acc_TD_Concept / segCount;
                end
            end

            if (nPref + nNon) >= opt.maxPercepts
                break;
            end

            
            segStatePref = curPref;
            segStart = t;

            
            segCount = 1;
            acc_BU_Prior   = (peP_P + peP_N);
            acc_TD_Prior   = (tdC_P + tdC_N);
            acc_BU_Concept = (peC_P + peC_N);
            acc_TD_Concept = (tdS_P + tdS_N);
        end
    end

    
    [nsP, nsN, ncP, ncN, npP, npN] = updateOUNoise(params, nsP, nsN, ncP, ncN, npP, npN);

    
    
    sP = updateSensoryRate(params, sP, sA_P, peS_P, tdS_P, nsP);
    sN = updateSensoryRate(params, sN, sA_N, peS_N, tdS_N, nsN);

    
    cP = updateConceptRate(params, cP, cA_P, cN, peC_P, tdC_P, ncP);
    cN = updateConceptRate(params, cN, cA_N, cP, peC_N, tdC_N, ncN);

    
    bP = params.priorLayer.bias.preferred;
    bN = params.priorLayer.bias.nonpreferred;
    pP = updatePriorRate(params, pP, pA_P, peP_P, bP, npP);
    pN = updatePriorRate(params, pN, pA_N, peP_N, bN, npN);

    
    
    sA_P = updateAdaptation(params, sA_P, sP);
    sA_N = updateAdaptation(params, sA_N, sN);
    cA_P = updateAdaptation(params, cA_P, cP);
    cA_N = updateAdaptation(params, cA_N, cN);
    pA_P = updateAdaptation(params, pA_P, pP);
    pA_N = updateAdaptation(params, pA_N, pN);

    
    if opt.progressEvery > 0 && mod(t, round(opt.progressEvery)) == 0
        fprintf('[LongStats] t=%d / %d (%.1f%%), percepts=%d\n', t, nT, 100*t/nT, (nPref+nNon));
    end
end


if opt.storeLastPercept && tracking && segCount > 0
    tEnd = t;
    if segStatePref
        nPref = nPref + 1;
        if nPref > cap
            [preferred, nonPreferred, cap] = growBuffers(preferred, nonPreferred, cap);
        end
        preferred.startPreferred(nPref) = segStart;
        preferred.endPreferred(nPref)   = tEnd;
        preferred.bottomUpPrior_Concept(nPref)   = acc_BU_Prior / segCount;
        preferred.topDownPrior_Concept(nPref)    = acc_TD_Prior / segCount;
        preferred.bottomUpConcept_Sensory(nPref) = acc_BU_Concept / segCount;
        preferred.topDownConcept_Sensory(nPref)  = acc_TD_Concept / segCount;
    else
        nNon = nNon + 1;
        if nNon > cap
            [preferred, nonPreferred, cap] = growBuffers(preferred, nonPreferred, cap);
        end
        nonPreferred.startNonPreferred(nNon) = segStart;
        nonPreferred.endNonPreferred(nNon)   = tEnd;
        nonPreferred.bottomUpPrior_Concept(nNon)   = acc_BU_Prior / segCount;
        nonPreferred.topDownPrior_Concept(nNon)    = acc_TD_Prior / segCount;
        nonPreferred.bottomUpConcept_Sensory(nNon) = acc_BU_Concept / segCount;
        nonPreferred.topDownConcept_Sensory(nNon)  = acc_TD_Concept / segCount;
    end
end


preferred = trimPreferred(preferred, nPref);
nonPreferred = trimNonPreferred(nonPreferred, nNon);

meta.nTimesteps = t;
meta.dt_ms = dt;
meta.simTime_sec = (t * dt) / 1000;
meta.numPreferredPercepts = nPref;
meta.numNonPreferredPercepts = nNon;

end


function y = stepFunction(theta, k, u)
y = 1./(1+exp((theta-u)./k));
end

function newRate = updateSensoryRate(params, curRate, curAdapt, pe, td, noiseVal)
adapt = params.adaptation.phi_weight * curAdapt;
if ~params.sensoryLayerNoise, noiseVal = 0; end
u = -adapt + pe + td + noiseVal;
sf = stepFunction(params.stepFunction.theta, params.stepFunction.k, u);
newRate = curRate + ((params.euler.dt / params.sensoryLayer.tau_timeconstant) * (-curRate + sf));
end

function newRate = updateConceptRate(params, curRate, curAdapt, otherConceptRate, pe, td, noiseVal)
mutual = params.beta_mutualInhibitionWeight * otherConceptRate;
adapt  = params.adaptation.phi_weight * curAdapt;
if ~params.conceptLayerNoise, noiseVal = 0; end
u = -mutual - adapt + pe + td + noiseVal;
sf = stepFunction(params.stepFunction.theta, params.stepFunction.k, u);
newRate = curRate + ((params.euler.dt / params.conceptLayer.tau_timeconstant) * (-curRate + sf));
end

function newRate = updatePriorRate(params, curRate, curAdapt, pe, bias, noiseVal)
adapt = params.adaptation.phi_weight * curAdapt;
if ~params.priorLayerNoise, noiseVal = 0; end
u = pe + noiseVal + bias - adapt;
sf = stepFunction(params.stepFunction.theta, params.stepFunction.k, u);
newRate = curRate + ((params.euler.dt / params.priorLayer.tau_timeconstant) * (-curRate + sf));
end

function newA = updateAdaptation(params, curA, curRate)
sf = stepFunction(params.stepFunction.theta, params.stepFunction.k, curRate);
newA = curA + ((params.euler.dt / params.adaptation.tau_timeconstant) * (-curA + sf));
end

function [nsP, nsN, ncP, ncN, npP, npN] = updateOUNoise(params, nsP, nsN, ncP, ncN, npP, npN)
dt = params.euler.dt;
tau = params.noise.tau;
sigma = params.noise.sigma;
coef = sigma * sqrt(2/tau);

nsP = nsP + dt * (-(nsP/tau) + coef * randn());
nsN = nsN + dt * (-(nsN/tau) + coef * randn());
ncP = ncP + dt * (-(ncP/tau) + coef * randn());
ncN = ncN + dt * (-(ncN/tau) + coef * randn());
npP = npP + dt * (-(npP/tau) + coef * randn());
npN = npN + dt * (-(npN/tau) + coef * randn());
end

function [preferred, nonPreferred, newCap] = growBuffers(preferred, nonPreferred, cap)
newCap = cap + 20000;
preferred.startPreferred(newCap,1) = 0;
preferred.endPreferred(newCap,1)   = 0;
preferred.bottomUpPrior_Concept(newCap,1)   = 0;
preferred.topDownPrior_Concept(newCap,1)    = 0;
preferred.bottomUpConcept_Sensory(newCap,1) = 0;
preferred.topDownConcept_Sensory(newCap,1)  = 0;

nonPreferred.startNonPreferred(newCap,1) = 0;
nonPreferred.endNonPreferred(newCap,1)   = 0;
nonPreferred.bottomUpPrior_Concept(newCap,1)   = 0;
nonPreferred.topDownPrior_Concept(newCap,1)    = 0;
nonPreferred.bottomUpConcept_Sensory(newCap,1) = 0;
nonPreferred.topDownConcept_Sensory(newCap,1)  = 0;
end

function preferred = trimPreferred(preferred, nPref)
preferred.startPreferred = preferred.startPreferred(1:nPref);
preferred.endPreferred   = preferred.endPreferred(1:nPref);
preferred.bottomUpPrior_Concept   = preferred.bottomUpPrior_Concept(1:nPref);
preferred.topDownPrior_Concept    = preferred.topDownPrior_Concept(1:nPref);
preferred.bottomUpConcept_Sensory = preferred.bottomUpConcept_Sensory(1:nPref);
preferred.topDownConcept_Sensory  = preferred.topDownConcept_Sensory(1:nPref);
end

function nonPreferred = trimNonPreferred(nonPreferred, nNon)
nonPreferred.startNonPreferred = nonPreferred.startNonPreferred(1:nNon);
nonPreferred.endNonPreferred   = nonPreferred.endNonPreferred(1:nNon);
nonPreferred.bottomUpPrior_Concept   = nonPreferred.bottomUpPrior_Concept(1:nNon);
nonPreferred.topDownPrior_Concept    = nonPreferred.topDownPrior_Concept(1:nNon);
nonPreferred.bottomUpConcept_Sensory = nonPreferred.bottomUpConcept_Sensory(1:nNon);
nonPreferred.topDownConcept_Sensory  = nonPreferred.topDownConcept_Sensory(1:nNon);
end
