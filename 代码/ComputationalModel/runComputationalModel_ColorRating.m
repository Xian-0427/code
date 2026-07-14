function output = runComputationalModel_ColorRating(params, timeline)

rng(params.randomSeed)

nT = params.nTimesteps;


output.priorLayer.rate.preferred = zeros(1, nT);
output.priorLayer.rate.nonpreferred = zeros(1, nT);
output.priorLayer.predictionError.preferred = zeros(1, nT);
output.priorLayer.predictionError.nonpreferred = zeros(1, nT);
output.priorLayer.adaptation.preferred = zeros(1, nT);
output.priorLayer.adaptation.nonpreferred = zeros(1, nT);

output.conceptLayer.rate.preferred = zeros(1, nT);
output.conceptLayer.rate.nonpreferred = zeros(1, nT);
output.conceptLayer.adaptation.preferred = zeros(1, nT);
output.conceptLayer.adaptation.nonpreferred = zeros(1, nT);
output.conceptLayer.predictionError.preferred = zeros(1, nT);
output.conceptLayer.predictionError.nonpreferred = zeros(1, nT);
output.conceptLayer.mutualInhibition.preferred = zeros(1, nT);
output.conceptLayer.mutualInhibition.nonpreferred = zeros(1, nT);
output.conceptLayer.topDown.preferred = zeros(1, nT);
output.conceptLayer.topDown.nonpreferred = zeros(1, nT);

output.sensoryLayer.rate.preferred = zeros(1, nT);
output.sensoryLayer.rate.nonpreferred = zeros(1, nT);
output.sensoryLayer.adaptation.preferred = zeros(1, nT);
output.sensoryLayer.adaptation.nonpreferred = zeros(1, nT);
output.sensoryLayer.predictionError.preferred = zeros(1, nT);
output.sensoryLayer.predictionError.nonpreferred = zeros(1, nT);
output.sensoryLayer.topDown.preferred = zeros(1, nT);
output.sensoryLayer.topDown.nonpreferred = zeros(1, nT);


output.priorLayer.noise.preferred = createOrnsteinUhlenbeckNoise(params);
output.priorLayer.noise.nonpreferred = createOrnsteinUhlenbeckNoise(params);
output.conceptLayer.noise.preferred = createOrnsteinUhlenbeckNoise(params);
output.conceptLayer.noise.nonpreferred = createOrnsteinUhlenbeckNoise(params);
output.sensoryLayer.noise.preferred = createOrnsteinUhlenbeckNoise(params);
output.sensoryLayer.noise.nonpreferred = createOrnsteinUhlenbeckNoise(params);


for t = 1:nT-1

    
    sensoryInput_t = timeline.input_ts(t);
    priorBias_pref_t = timeline.bias_pref_ts(t);
    priorBias_non_t  = timeline.bias_non_ts(t);

    
    [output.sensoryLayer.rate.preferred(t+1), ...
     output.sensoryLayer.predictionError.preferred(t+1), ...
     output.sensoryLayer.topDown.preferred(t+1)] = ...
        calculateSensoryLayerRate(params, ...
            output.sensoryLayer.rate.preferred(t), ...
            output.sensoryLayer.adaptation.preferred(t), ...
            output.conceptLayer.rate.preferred(t), ...
            output.sensoryLayer.noise.preferred(t), ...
            sensoryInput_t);

    [output.sensoryLayer.rate.nonpreferred(t+1), ...
     output.sensoryLayer.predictionError.nonpreferred(t+1), ...
     output.sensoryLayer.topDown.nonpreferred(t+1)] = ...
        calculateSensoryLayerRate(params, ...
            output.sensoryLayer.rate.nonpreferred(t), ...
            output.sensoryLayer.adaptation.nonpreferred(t), ...
            output.conceptLayer.rate.nonpreferred(t), ...
            output.sensoryLayer.noise.nonpreferred(t), ...
            sensoryInput_t);

    
    [output.conceptLayer.rate.preferred(t+1), ...
     output.conceptLayer.mutualInhibition.preferred(t+1), ...
     output.conceptLayer.predictionError.preferred(t+1), ...
     output.conceptLayer.topDown.preferred(t+1)] = ...
        calculateConceptLayerRate(params, ...
            output.conceptLayer.rate.preferred(t), ...
            output.conceptLayer.adaptation.preferred(t), ...
            output.conceptLayer.rate.nonpreferred(t), ...
            output.sensoryLayer.rate.preferred(t), ...
            output.priorLayer.rate.preferred(t), ...
            output.conceptLayer.noise.preferred(t));

    [output.conceptLayer.rate.nonpreferred(t+1), ...
     output.conceptLayer.mutualInhibition.nonpreferred(t+1), ...
     output.conceptLayer.predictionError.nonpreferred(t+1), ...
     output.conceptLayer.topDown.nonpreferred(t+1)] = ...
        calculateConceptLayerRate(params, ...
            output.conceptLayer.rate.nonpreferred(t), ...
            output.conceptLayer.adaptation.nonpreferred(t), ...
            output.conceptLayer.rate.preferred(t), ...
            output.sensoryLayer.rate.nonpreferred(t), ...
            output.priorLayer.rate.nonpreferred(t), ...
            output.conceptLayer.noise.nonpreferred(t));

    
    [output.priorLayer.rate.preferred(t+1), ...
     output.priorLayer.predictionError.preferred(t+1)] = ...
        calculatePriorRate(params, ...
            output.priorLayer.rate.preferred(t), ...
            output.priorLayer.adaptation.preferred(t), ...
            output.conceptLayer.rate.preferred(t), ...
            priorBias_pref_t, ...
            output.priorLayer.noise.preferred(t));

    [output.priorLayer.rate.nonpreferred(t+1), ...
     output.priorLayer.predictionError.nonpreferred(t+1)] = ...
        calculatePriorRate(params, ...
            output.priorLayer.rate.nonpreferred(t), ...
            output.priorLayer.adaptation.nonpreferred(t), ...
            output.conceptLayer.rate.nonpreferred(t), ...
            priorBias_non_t, ...
            output.priorLayer.noise.nonpreferred(t));

    
    output.sensoryLayer.adaptation.preferred(t+1) = calculateAdaptation(params, output.sensoryLayer.adaptation.preferred(t), output.sensoryLayer.rate.preferred(t));
    output.sensoryLayer.adaptation.nonpreferred(t+1) = calculateAdaptation(params, output.sensoryLayer.adaptation.nonpreferred(t), output.sensoryLayer.rate.nonpreferred(t));
    output.conceptLayer.adaptation.preferred(t+1) = calculateAdaptation(params, output.conceptLayer.adaptation.preferred(t), output.conceptLayer.rate.preferred(t));
    output.conceptLayer.adaptation.nonpreferred(t+1) = calculateAdaptation(params, output.conceptLayer.adaptation.nonpreferred(t), output.conceptLayer.rate.nonpreferred(t));
    output.priorLayer.adaptation.preferred(t+1) = calculateAdaptation(params, output.priorLayer.adaptation.preferred(t), output.priorLayer.rate.preferred(t));
    output.priorLayer.adaptation.nonpreferred(t+1) = calculateAdaptation(params, output.priorLayer.adaptation.nonpreferred(t), output.priorLayer.rate.nonpreferred(t));

end

end



function y = stepFunction(theta, k, u)
y = 1./(1+exp((theta-u)./k));
end

function [newPriorRate, predictionError] = calculatePriorRate(params, currentPriorRate, currentAdaptation, currentConceptRate, priorBias, noise)

predictionError = max(0, params.predictionErrorWeight_PriorLayer * (currentConceptRate - currentPriorRate));
adaptation = params.adaptation.phi_weight * currentAdaptation;

if ~params.priorLayerNoise
    noise = 0;
end

u = predictionError + noise + priorBias - adaptation;
s = stepFunction(params.stepFunction.theta, params.stepFunction.k, u);
newPriorRate = currentPriorRate + ((params.euler.dt / params.priorLayer.tau_timeconstant) * (-currentPriorRate + s));

end

function [newConceptRate, mutualInhibition, predictionError, topDown] = calculateConceptLayerRate(params, currentConceptRate, currentAdaptation, currentConceptRate_OtherPop, currentSensoryRate, currentPriorRate, noise)

mutualInhibition = params.beta_mutualInhibitionWeight * currentConceptRate_OtherPop;
adaptation = params.adaptation.phi_weight * currentAdaptation;
predictionError = max(0, params.predictionErrorWeight_delta * (currentSensoryRate - currentConceptRate));
topDown = params.topDownPriorWeight_eta * currentPriorRate;

if ~params.conceptLayerNoise
    noise = 0;
end

u = -mutualInhibition - adaptation + predictionError + topDown + noise;
s = stepFunction(params.stepFunction.theta, params.stepFunction.k, u);
newConceptRate = currentConceptRate + ((params.euler.dt / params.conceptLayer.tau_timeconstant) * (-currentConceptRate + s));

end

function [newSensoryRate, predictionError, topDown] = calculateSensoryLayerRate(params, currentSensoryRate, currentAdaptation, currentConceptRate, noise, sensoryInput)

adaptation = params.adaptation.phi_weight * currentAdaptation;
predictionError = max(0, params.predictionErrorWeight_delta * (sensoryInput - currentSensoryRate));
topDown = params.topDownPredictionWeight_eta * currentConceptRate;

if ~params.sensoryLayerNoise
    noise = 0;
end

u = -adaptation + predictionError + topDown + noise;
s = stepFunction(params.stepFunction.theta, params.stepFunction.k, u);
newSensoryRate = currentSensoryRate + ((params.euler.dt / params.sensoryLayer.tau_timeconstant) * (-currentSensoryRate + s));

end

function newAdaptation = calculateAdaptation(params, currentAdaptation, currentRate)

s = stepFunction(params.stepFunction.theta, params.stepFunction.k, currentRate);
newAdaptation = currentAdaptation + ((params.euler.dt / params.adaptation.tau_timeconstant) * (-currentAdaptation + s));

end
