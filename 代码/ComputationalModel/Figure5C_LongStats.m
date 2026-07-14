function Figure5C_LongStats(preferredPercepts, nonPreferredPercepts, dt_ms, outDir)


if nargin < 4 || isempty(outDir)
    outDir = fullfile(pwd, 'Figures');
end
if ~exist(outDir,'dir'); mkdir(outDir); end

preferredColor    = [214 39 40] / 255;
nonpreferredColor = [31 119 180] / 255;


preferredDur_ms    = (preferredPercepts.endPreferred - preferredPercepts.startPreferred) * dt_ms;
nonPreferredDur_ms = (nonPreferredPercepts.endNonPreferred - nonPreferredPercepts.startNonPreferred) * dt_ms;

figure('Color','w');
binWidth = 100; 
maxDuration = ceil(max([preferredDur_ms; nonPreferredDur_ms]) / binWidth) * binWidth;
bins = 0:binWidth:maxDuration;

prefCounts = hist(preferredDur_ms, bins);
nonCounts  = hist(nonPreferredDur_ms, bins);

bar(bins, 100*(prefCounts/sum(prefCounts)), 'edgecolor', preferredColor, 'facecolor','none');
hold on;
bar(bins, 100*(nonCounts/sum(nonCounts)),  'edgecolor', nonpreferredColor, 'facecolor','none');

axis([0 10000 0 15]);
box off; axis square;
xlabel('Duration (ms)');
ylabel('% percepts');
legend({'Preferred percepts','Non-Preferred percepts'},'Location','northeast');

outFile = fullfile(outDir, 'Figure5C_LongStats.png');
print('-dpng','-r300', outFile);
fprintf('Saved 5C to: %s\n', outFile);
end
