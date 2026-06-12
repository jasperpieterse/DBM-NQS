load CPU.mat 
R1 = results;

load FPGA.mat
R2 = results;


N = 7; % Number of qubits
actual_energy = -8.9879; % Actual energy value from the results
actual_energy_per_node = actual_energy / N; % Energy per node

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
        % plot(1:length(R2.Emean), R2.Emean / N, 'LineWidth', 3.0, 'Color', customColors(2, :));


        plot(1:length(R1.Emean), R1.Emean / N, '-o', ...
        'LineWidth', 3.0, ...
        'Color', customColors(1,:), ...
        'MarkerSize', 6, ...
        'MarkerFaceColor', customColors(1,:), ...
        'MarkerEdgeColor', customColors(1,:));

        plot(1:length(R2.Emean), R2.Emean / N, '-o', ...
        'LineWidth', 3.0, ...
        'Color', customColors(2,:), ...
        'MarkerSize', 6, ...
        'MarkerFaceColor', customColors(2,:), ...
        'MarkerEdgeColor', customColors(2,:));


        % Plot the actual energy value as a dashed line
        yline(actual_energy_per_node, '--k', 'Actual Energy', ...
        'LineWidth', 3.0, ...
        'LabelHorizontalAlignment', 'left', ...
        'FontSize', 24);

        % Add labels and title to the plot
        set(gca, 'FontSize', 30);  % Adjust font size of the axes
        xlabel('Iterations', 'FontName', 'Helvetica', 'FontSize', 30);
        ylabel('E/N', 'FontName', 'Helvetica','FontSize', 30);
        % title('NQS Training: 7 Qubits', 'FontName', 'Helvetica', 'FontSize', 34, 'FontWeight', 'bold');

        % Add legend entries
        legend({'CPU', 'FPGA',}, ...
               'Location', 'northeast', ...
               'FontName', 'Helvetica', 'FontSize', 20);

        % Set x-axis to logarithmic scale
        set(gca, 'XScale', 'log');
        set(gca, 'XTick', [1, 10, 100, 1000, 10000]);
        xlim([1, length(R1.Emean)]);  % Adjust x-axis limits for better visibility
        ylim([-1.3,-.97])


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
exportgraphics(gcf, 'FigFPGA_DBM_energy.pdf', 'Resolution', 300, 'BackgroundColor', 'none');

% Compute moving average
window_size = 10;
epsilon_R1= movmean(abs(R1.Emean - actual_energy) ./ abs(actual_energy), window_size);
epsilon_R2 = movmean(abs(R2.Emean - actual_energy) ./ abs(actual_energy), window_size);


% % Create a new figure
fig2 = figure;
        hold on;  

        % Plot the relative error (log-log scale) with a more muted color scheme
        plot(1:length(epsilon_R1), epsilon_R1, 'LineWidth', 3.0, 'Color', customColors(1, :));
        plot(1:length(epsilon_R2), epsilon_R2, 'LineWidth', 3.0, 'Color', customColors(2, :));

        % Set the y-axis to logarithmic scale
        set(gca, 'YScale', 'log');

        % Labeling the plot
        set(gca, 'FontSize', 30);  % Adjust font size of the axes
        xlabel('Iterations', 'FontName', 'Helvetica','FontSize', 30);
        ylabel('\epsilon_{rel}', 'FontName', 'Helvetica','FontSize', 30);
        % title('NQS Training: 7 Qubits', 'FontName', 'Helvetica', 'FontSize', 34, 'FontWeight', 'bold');


        % Adjust the x-axis scale for better visualization if necessary
        xlim([1, length(results.Emean)]);
        set(gca, 'XTick', [1, 10, 100, 1000, 10000]);
        ylim([1e-5, 1e0]);  % Set y-axis limits for better visibility
        set(gca, 'Ytick', [1e-5, 1e-4, 1e-3,1e-2,1e-1, 1e0]);  % Set y-ticks for better readability   
        set(gca, 'XScale', 'log');  % Use logarithmic scale for x-axis if appropriate

        legend({'CPU', 'FPGA'}, ...
               'Location', 'northeast', ...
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
exportgraphics(gcf, 'FigFPGA_DBM_rel_error.pdf', 'Resolution', 300, 'BackgroundColor', 'none');

%% ===================== ZOOMED FINAL 80 ITERATIONS =====================
last_n = 80;

n1 = length(R1.Emean);
n2 = length(R2.Emean);
n  = min(n1,n2);

idx_zoom = (n-last_n+1):n;

E1_zoom = R1.Emean(idx_zoom) / N;
E2_zoom = R2.Emean(idx_zoom) / N;

fig3 = figure;
hold on;

plot(idx_zoom, E1_zoom, '-o', ...
    'LineWidth', 3.0, ...
    'Color', customColors(1,:), ...
    'MarkerSize', 6, ...
    'MarkerFaceColor', customColors(1,:), ...
    'MarkerEdgeColor', customColors(1,:));

plot(idx_zoom, E2_zoom, '-o', ...
    'LineWidth', 3.0, ...
    'Color', customColors(2,:), ...
    'MarkerSize', 6, ...
    'MarkerFaceColor', customColors(2,:), ...
    'MarkerEdgeColor', customColors(2,:));

yline(actual_energy_per_node, '--k', ...
    'LineWidth', 3.0);

% Tight automatic zoom around final convergence
all_zoom = [E1_zoom(:); E2_zoom(:); actual_energy_per_node];
pad = 0.05 * (max(all_zoom) - min(all_zoom) + eps);
ylim([min(all_zoom)-pad, max(all_zoom)+pad]);

xlim([idx_zoom(1), idx_zoom(end)]);

set(gca,'FontName','Helvetica','FontSize',30);
xlabel('Iterations','FontName','Helvetica','FontSize',30);
ylabel('E/N','FontName','Helvetica','FontSize',30);

% title('NQS Training: 7 Qubits', ...
%     'FontName','Helvetica','FontSize',34,'FontWeight','bold');

legend({'CPU','FPGA'}, ...
       'Location','northeast', ...
       'FontName','Helvetica','FontSize',20);

grid on;
box off;
hold off;

% Standard figure sizing
set(fig3,'Units','Inches');
fig_pos = [1 1 8 6];
set(fig3,'Position',fig_pos);
set(fig3,'PaperUnits','Inches');
set(fig3,'PaperPosition',fig_pos);
set(fig3,'PaperSize',fig_pos(3:4));

exportgraphics(fig3, ...
    'FigFPGA_DBM_energy_zoom.pdf', ...
    'ContentType','vector', ...
    'BackgroundColor','none');
