load parameters.mat
load graph.mat


load results.mat
R1 = results;

load results_cl_v2.mat
R2 = results;

load results_explicit.mat
R3 = results;

load results_NT4e5.mat
R4 = results;

N = 40;
actual_energy = -50.9427;
actual_energy_per_node = actual_energy / N; % Energy per node

sample_4e5_line = -45.6132 / N; % Energy per node for 4e5 samples singke-chain Gibbs sampling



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

fig1 = figure;
        hold on;
        % Plot the energy values for normal and symmetric RBMs
        % plot(1:length(R1.Emean), R1.Emean / N, 'LineWidth', 3.0, 'Color', customColors(1, :));
        plot(1:length(R4.Emean), R4.Emean / N, 'LineWidth', 3.0, 'Color', customColors(1, :));
        plot(1:length(R3.Emean), R3.Emean / N, 'LineWidth', 3.0, 'Color', customColors(8, :));
        plot(1:length(R2.Emean), R2.Emean / N, 'LineWidth', 3.0, 'Color', customColors(2, :));


        % Plot the actual energy value as a dashed line
        yline(actual_energy_per_node, '--k', 'Actual Energy', ...
        'LineWidth', 3.0, ...
        'LabelHorizontalAlignment', 'left', ...
        'FontSize', 24);

        % % Plot the 4e5 samples single-chain Gibbs sampling energy as a dashed line
        % yline(sample_4e5_line, '--k', '4e5 Samples Gibbs', ...
        % 'LineWidth', 3.0, ...
        % 'LabelHorizontalAlignment', 'left', ...
        % 'FontSize', 24, ...
        % 'Color', customColors(1, :));

        % Add labels and title to the plot
        set(gca, 'FontSize', 30);  % Adjust font size of the axes
        xlabel('Iterations', 'FontName', 'Helvetica', 'FontSize', 30);
        ylabel('E/N', 'FontName', 'Helvetica','FontSize', 30);
        % title('NQS Training: 40 Qubits', 'FontName', 'Helvetica', 'FontSize', 34, 'FontWeight', 'bold');

        % Add legend entries
        legend({'Single Sampling','DSA','Dual Sampling'}, ...
               'Location', 'northeast', ...
               'FontName', 'Helvetica', 'FontSize', 20);

        % Set x-axis to logarithmic scale
        set(gca, 'XScale', 'log');
        set(gca, 'XTick', [1, 10, 100, 1000, 10000]);
        xlim([1, length(R1.Emean)]);  % Adjust x-axis limits for better visibility
        ylim([-1.5,0])

        

        % Add gridlines
        grid on;
        box off;                

hold off;


% Set figure size and properties
set(fig1, 'Units', 'Inches');
fig_pos = [1, 1, 8, 6];  % [x, y, width, height] in inches
set(fig1, 'Position', fig_pos);
set(fig1, 'PaperUnits', 'Inches');
set(fig1, 'PaperPosition', fig_pos);
set(fig1, 'PaperSize', fig_pos(3:4));

% Save
exportgraphics(gcf, 'FigDualSampling_energy.pdf', 'Resolution', 300, 'BackgroundColor', 'none');

% Compute moving average
window_size = 10;
epsilon_R1= movmean(abs(R1.Emean - actual_energy) ./ abs(actual_energy), window_size);
epsilon_R2 = movmean(abs(R2.Emean - actual_energy) ./ abs(actual_energy), window_size);
epsilon_R3 = movmean(abs(R3.Emean - actual_energy) ./ abs(actual_energy), window_size);
epsilon_R4 = movmean(abs(R4.Emean - actual_energy) ./ abs(actual_energy), window_size);

sample_4e5_line = -45.6132; % Total energy for 4e5 samples single-chain Gibbs sampling
% turn int an array of the same length as epsilon_R1
epsilon_4e5 = movmean(abs(sample_4e5_line - actual_energy) ./ abs(actual_energy) * ones(size(epsilon_R1)), window_size);


% % Create a new figure
fig2 = figure;
        hold on;  

        % Plot the relative error (log-log scale) with a more muted color scheme
        % plot(1:length(epsilon_R1), epsilon_R1, 'LineWidth', 3.0, 'Color', customColors(1, :));
        plot(1:length(epsilon_R4), epsilon_R4, 'LineWidth', 3.0, 'Color', customColors(1, :));
        plot(1:length(epsilon_R3), epsilon_R3, 'LineWidth', 3.0, 'Color', customColors(8, :));
        plot(1:length(epsilon_R2), epsilon_R2, 'LineWidth', 3.0, 'Color', customColors(2, :));
        % plot(1:length(epsilon_4e5), epsilon_4e5, '--', 'LineWidth', 3.0, 'Color', customColors(1, :));

        % Set the y-axis to logarithmic scale
        set(gca, 'YScale', 'log');

        % Labeling the plot
        set(gca, 'FontSize', 30);  % Adjust font size of the axes
        xlabel('Iterations', 'FontName', 'Helvetica','FontSize', 30);
        ylabel('\epsilon_{rel}', 'FontName', 'Helvetica','FontSize', 30);
        % title('NQS Training: 40 Qubits', 'FontName', 'Helvetica', 'FontSize', 34, 'FontWeight', 'bold');


        % Adjust the x-axis scale for better visualization if necessary
        xlim([1, length(results.Emean)]);
        set(gca, 'XTick', [1, 10, 100, 1000, 10000]);
        ylim([1e-3, 1e0]);  % Set y-axis limits for better visibility
        set(gca, 'YTick', [1e-5, 1e-4, 1e-3, 1e-2, 1e-1, 1e0]);  % Set y-ticks for logarithmic scale
        set(gca, 'XScale', 'log');  % Use logarithmic scale for x-axis if appropriate

        % Add legend entries
        legend({'Single Sampling','Deep Semi-Analytical','Dual Sampling'},...
               'Location', 'southwest', ...
               'FontName', 'Helvetica','FontSize', 20);

        grid on;

        box off;
        hold off;

% Set figure size and properties
set(fig2, 'Units', 'Inches');
fig_pos = [1, 1, 8, 6];  % Same size for consistency
set(fig2, 'Position', fig_pos);
set(fig2, 'PaperUnits', 'Inches');
set(fig2, 'PaperPosition', fig_pos);
set(fig2, 'PaperSize', fig_pos(3:4));

% Save as PNG with 300 dpi
exportgraphics(gcf, 'FigDualSampling_rel_error.pdf', 'Resolution', 300, 'BackgroundColor', 'none');