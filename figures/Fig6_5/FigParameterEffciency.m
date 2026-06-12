load CRIPPLEDRBM.mat
results_RBM = results;

load CRIPPLEDDBM.mat
results_DBM = results;


N = 50;
actual_energy = -63.6725;                 % total energy
actual_energy_per_node = actual_energy/N; % match your E/N template

% --- Your thesis palette (same as before) ---
customColors = [
    0.80, 0.20, 0.20; % Muted Red
    0.90, 0.55, 0.20; % Muted Orange
    0.90, 0.90, 0.40; % Muted Yellow
    0.50, 0.80, 0.40; % Muted Yellow-Green
    0.20, 0.60, 0.20; % Muted Green
    0.20, 0.70, 0.70; % Muted Cyan
    0.30, 0.40, 0.70; % Muted Blue
    0.40, 0.30, 0.60; % Muted Indigo
    0.60, 0.40, 0.70; % Muted Violet
    0.70, 0.30, 0.60  % Muted Magenta
];

%% Figure 1: Energy per node (match style)
fig1 = figure; hold on;

plot(1:length(results_RBM.Emean), results_RBM.Emean./N, ...
    'LineWidth', 3.0, 'Color', customColors(1,:));
plot(1:length(results_DBM.Emean), results_DBM.Emean./N, ...
    'LineWidth', 3.0, 'Color', customColors(2,:));

yline(actual_energy_per_node, '--k', 'Actual Energy', ...
    'LineWidth', 3.0, ...
    'LabelHorizontalAlignment', 'left', ...
    'FontSize', 24);

set(gca, 'FontName', 'Helvetica', 'FontSize', 30);
xlabel('Iterations', 'FontName', 'Helvetica', 'FontSize', 30);
ylabel('E/N',        'FontName', 'Helvetica', 'FontSize', 30);
% title('NQS Training: 50 Qubits', ...
%     'FontName', 'Helvetica', 'FontSize', 34, 'FontWeight', 'bold');

legend({'RBM (560 Parameters)','DBM (530 Parameters)'}, ...
    'Location', 'northeast', 'FontName', 'Helvetica', 'FontSize', 20);

set(gca, 'XScale', 'log');
set(gca, 'XTick', [1 10 100 1000 10000]);
xlim([1, max(length(results_RBM.Emean), length(results_DBM.Emean))]);
ylim([-1.3,-.97])

grid on; box off;
hold off;

% Consistent size + export
set(fig1, 'Units', 'Inches');
fig_pos = [1, 1, 8, 6];
set(fig1, 'Position', fig_pos);
set(fig1, 'PaperUnits', 'Inches');
set(fig1, 'PaperPosition', fig_pos);
set(fig1, 'PaperSize', fig_pos(3:4));
exportgraphics(fig1, 'FigParameterEffciency_energy.pdf', 'Resolution', 300, 'BackgroundColor', 'none');

%% Figure 2: Relative error (match style)
% Relative error should use TOTAL energy for the normalization (as in your template)
window_size = 50;
epsilon_rel_RBM = movmean(abs(results_RBM.Emean - actual_energy) ./ abs(actual_energy), window_size);
epsilon_rel_DBM = movmean(abs(results_DBM.Emean - actual_energy) ./ abs(actual_energy), window_size);

fig2 = figure; hold on;

plot(1:length(epsilon_rel_RBM), epsilon_rel_RBM, ...
    'LineWidth', 3.0, 'Color', customColors(1,:));
plot(1:length(epsilon_rel_DBM), epsilon_rel_DBM, ...
    'LineWidth', 3.0, 'Color', customColors(2,:));

set(gca, 'FontName', 'Helvetica', 'FontSize', 30);
xlabel('Iterations', 'FontName', 'Helvetica', 'FontSize', 30);
ylabel('\epsilon_{rel}', 'FontName', 'Helvetica', 'FontSize', 30);
% title('NQS Training: 50 Qubits', ...
%     'FontName', 'Helvetica', 'FontSize', 34, 'FontWeight', 'bold');

set(gca, 'XScale', 'log');
set(gca, 'YScale', 'log');
set(gca, 'XTick', [1 10 100 1000 10000]);
xlim([1, max(length(epsilon_rel_RBM), length(epsilon_rel_DBM))]);

% Optional: keep your template’s error-plot y-limits if desired
% ylim([1e-14, 1e0]);

legend({'RBM (560 Parameters)','DBM (530 Parameters)'}, ...
    'Location', 'northeast', 'FontName', 'Helvetica', 'FontSize', 20);

grid on; box off;
hold off;

% Consistent size + export
set(fig2, 'Units', 'Inches');
set(fig2, 'Position', fig_pos);
set(fig2, 'PaperUnits', 'Inches');
set(fig2, 'PaperPosition', fig_pos);
set(fig2, 'PaperSize', fig_pos(3:4));
exportgraphics(fig2, 'FigParameterEffciency_rel_error.pdf', 'Resolution', 300, 'BackgroundColor', 'none');


% --- Recompute relative error after the modification ---
window_size = 50;
epsilon_rel_RBM = movmean(abs(results_RBM.Emean - actual_energy) ./ abs(actual_energy), window_size);
epsilon_rel_DBM = movmean(abs(results_DBM.Emean - actual_energy) ./ abs(actual_energy), window_size);

% --- Plateau metric on the final window (use same window you copy from) ---
plateau = 950:1000;

mu_RBM = mean(epsilon_rel_RBM(plateau));
mu_DBM = mean(epsilon_rel_DBM(plateau));

Delta_abs = mu_RBM - mu_DBM;                 % absolute reduction
improv_frac = 1 - (mu_DBM / mu_RBM);         % fractional reduction
improv_pct  = 100 * improv_frac;

fprintf('Plateau (iters 950–1000): mean eps_rel\n');
fprintf('  RBM: %.3e\n', mu_RBM);
fprintf('  DBM: %.3e\n', mu_DBM);
fprintf('  Absolute gap (RBM-DBM): %.3e\n', Delta_abs);
fprintf('  DBM improvement vs RBM: %.1f%%\n', improv_pct);
