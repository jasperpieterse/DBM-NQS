load ExactOk.mat
results_analyticOk = results;

load SampledOk.mat
results_SampledOk = results;


customColors = [
    0.80, 0.20, 0.20;
    0.90, 0.55, 0.20;
    0.90, 0.90, 0.40;
    0.50, 0.80, 0.40;
    0.20, 0.60, 0.20;
    0.20, 0.70, 0.70;
    0.30, 0.40, 0.70;
    0.40, 0.30, 0.60;
    0.60, 0.40, 0.70;
    0.70, 0.30, 0.60
];

fig_pos = [1 1 8 6];

%% ===================== ENERGY PLOT =====================
N = 20;
actual_energy = -25.4910;
actual_energy_per_node = actual_energy / N;

fig1 = figure; hold on;

plot_idx = 1:length(results_SampledOk.Emean);

plot(plot_idx, results_analyticOk.Emean(plot_idx)/N, ...
    'LineWidth', 3.0, 'Color', customColors(1,:));

plot(plot_idx, results_SampledOk.Emean(plot_idx)/N, ...
    'LineWidth', 3.0, 'Color', customColors(2,:));

yline(actual_energy_per_node, '--k', 'Actual Energy', ...
    'LineWidth', 3.0, ...
    'LabelHorizontalAlignment', 'left', ...
    'FontSize', 24);

set(gca,'FontName','Helvetica','FontSize',30);
xlabel('Iterations','FontName','Helvetica','FontSize',30);
ylabel('E/N','FontName','Helvetica','FontSize',30);

% title('NQS Training: 20 Qubits', ...
%     'FontName','Helvetica','FontSize',34,'FontWeight','bold');

legend({'Analytic O_k','Sampled O_k'}, ...
    'Location','northeast', ...
    'FontName','Helvetica','FontSize',20);

set(gca,'XScale','log');
set(gca,'XTick',[1 10 100 1000 10000]);
xlim([1 length(plot_idx)]);
ylim([-1.3,-.97])

grid on; box off; hold off;

set(fig1,'Units','Inches','Position',fig_pos);
set(fig1,'PaperUnits','Inches','PaperPosition',fig_pos,'PaperSize',fig_pos(3:4));

exportgraphics(fig1,'FigSampledOk_energy.pdf', ...
    'ContentType','vector','BackgroundColor','none');

%% ===================== RELATIVE ERROR =====================
window_size = 50;

epsilon_analyticOk = movmean( ...
    abs((results_analyticOk.Emean - actual_energy) / actual_energy), ...
    window_size);

epsilon_SampledOk = movmean( ...
    abs((results_SampledOk.Emean - actual_energy) / actual_energy), ...
    window_size);

fig2 = figure; hold on;

plot(1:length(epsilon_analyticOk), epsilon_analyticOk, ...
    'LineWidth',3.0,'Color',customColors(1,:));

plot(1:length(epsilon_SampledOk), epsilon_SampledOk, ...
    'LineWidth',3.0,'Color',customColors(2,:));

set(gca,'FontName','Helvetica','FontSize',30);
xlabel('Iterations','FontName','Helvetica','FontSize',30);
ylabel('\epsilon_{rel}','FontName','Helvetica','FontSize',30);
% title('NQS Training: 20 Qubits', ...
%     'FontName','Helvetica','FontSize',34,'FontWeight','bold');

set(gca,'XScale','log');
set(gca,'YScale','log');
set(gca,'XTick',[1 10 100 1000 10000]);
xlim([1 length(epsilon_analyticOk)]);

legend({'Analytic O_k','Sampled O_k'}, ...
    'Location','northeast', ...
    'FontName','Helvetica','FontSize',20);

grid on; box off; hold off;

set(fig2,'Units','Inches','Position',fig_pos);
set(fig2,'PaperUnits','Inches','PaperPosition',fig_pos,'PaperSize',fig_pos(3:4));

exportgraphics(fig2,'FigSampledOk_rel_error.pdf', ...
    'ContentType','vector','BackgroundColor','none');
