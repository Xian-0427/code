function Figure5D_LongStats(preferredPercepts, nonPreferredPercepts, outDir)


if nargin < 3 || isempty(outDir)
    outDir = fullfile(pwd, 'Figures');
end
if ~exist(outDir,'dir'); mkdir(outDir); end

preferredColor    = [214 39 40] / 255;
nonpreferredColor = [31 119 180] / 255;

figure('Color','w');

subplot(2,2,1);
plotHistOverlay(preferredPercepts.topDownPrior_Concept, nonPreferredPercepts.topDownPrior_Concept, ...
    preferredColor, nonpreferredColor, 'Top-down Prior→Concept', '% Percepts');

subplot(2,2,2);
plotHistOverlay(preferredPercepts.bottomUpPrior_Concept, nonPreferredPercepts.bottomUpPrior_Concept, ...
    preferredColor, nonpreferredColor, 'Bottom-up PE (Concept→Prior)', '% Percepts');

subplot(2,2,3);
plotHistOverlay(preferredPercepts.topDownConcept_Sensory, nonPreferredPercepts.topDownConcept_Sensory, ...
    preferredColor, nonpreferredColor, 'Top-down Concept→Sensory', '% Percepts');

subplot(2,2,4);
plotHistOverlay(preferredPercepts.bottomUpConcept_Sensory, nonPreferredPercepts.bottomUpConcept_Sensory, ...
    preferredColor, nonpreferredColor, 'Bottom-up PE (Sensory→Concept)', '% Percepts');

outFile = fullfile(outDir, 'Figure5D_LongStats.png');
print('-dpng','-r300', outFile);
fprintf('Saved 5D to: %s\n', outFile);
end

function plotHistOverlay(x1, x2, c1, c2, xlab, ylab)
x1 = x1(:); x2 = x2(:);
maxValue = ceil(max([x1; x2])*10)/10;
minValue = floor(min([x1; x2])*10)/10;
bins = minValue:0.005:maxValue;

h1 = hist(x1, bins);
h2 = hist(x2, bins);

bar(bins, 100*(h1/sum(h1)), 'edgecolor', c1, 'facecolor','none'); hold on;
bar(bins, 100*(h2/sum(h2)), 'edgecolor', c2, 'facecolor','none');

box off; axis square;
xlabel(xlab); ylabel(ylab);
legend({'Preferred','Non-Preferred'}, 'Location','northeast');
end
