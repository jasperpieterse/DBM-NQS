function fig = plot_single_run(results, graph, params)
    % Function to plot results and save the plot, returns the figure handle

    % Create figure for energy vs iteration plot
    fig = figure;
    hold on;

    % Plot energy vs iterations
    plot(1:length(results.Emean), results.Emean, 'LineWidth', 2.0, 'Color', [1.0, 0.36, 0.33]);  % ML result with color
    plot(1:length(results.Emean), params.actual_energy * ones(1, length(results.Emean)), '--k', 'LineWidth', 2.0);  % Exact aenergy
    
    % Plot \Gamma = 0 line
    % plot(1:params.maxIter, -params.J * graph.nv * ones(1, params.maxIter), '-.k', 'LineWidth', 2.0);

    % Add labels and title to the plot
    xlabel('Number of Iterations', 'FontSize', 14);
    ylabel('Energy', 'FontSize', 14);
    title('Energy vs Iterations', 'FontSize', 16, 'FontWeight', 'bold');
    
    % Set x-axis to logarithmic scale
    set(gca, 'XScale', 'log');

    % Set scales to logarithmic for better visualization;
    % set(gca, 'XScale', 'log');

    % Add gridlines
    grid on;

    % Add legend with improved formatting
    legend({'ML Energy', 'Exact Energy'}, 'Location', 'best', 'FontSize', 12);
    % legend({'ML Energy', 'Exact Energy', '\\Gamma = 0'}, 'Location', 'best', 'FontSize', 12);

    % Get time string
    minutes = floor(results.TimeElapsed / 60);
    seconds = mod(results.TimeElapsed, 60);
    time_str = sprintf('%.0f min %.0f sec', minutes, seconds);

    burn_in = floor(0.5 * params.maxIter);    % e.g. discard first 90% of iterations
    Es = results.Emean(burn_in+1 : end);      
    Exact = params.actual_energy;

    rel_error_mean  = (mean(Es)  - Exact) / abs(Exact);
    rel_error_sigma =  std(Es) / abs(Exact);

        
    % Add annotation for parameters, placed in lower left corner
    annotation('textbox', [0.13, 0.4, 0.4, 0.15], ... % [X,Y,W,H]
        'String', {['Graph: ', graph.name], ...
                   ['Sampler: ', params.sampler_str], ...
                   ['Optimizer: ', params.optimizer_str], ...
                   ['Ok: ', params.Ok_str], ...
                   ['Eloc: ', params.Eloc_str], ...
                   ['Qubits: ', num2str(graph.nv)], ...
                   ['Rel Error: ', sprintf('%.2e ± %.2e', rel_error_mean, rel_error_sigma)], ...
                   ['Time Elapsed: ', time_str, ' s'], ...
                   ['Sample Size: ', num2str(params.NT)], ...
                   ['Timestamp: ', char(params.run_timestamp)]}, ...
        'FontSize', 12, 'EdgeColor', 'none', 'BackgroundColor', 'none', 'Interpreter', 'none');

    % Improve figure aesthetics
    set(gca, 'FontSize', 12);  % Adjust font size of the axis
    box on;  % Add a box boundary to the plot
end
