function fig = plot_relative_error(results, graph, params)
    % Function to plot the relative error between inferred energy and true energy

    % Compute relative error
    raw_error = abs((results.Emean - params.actual_energy) / params.actual_energy);
    
    % Compute moving average
    window_size = 10;
    epsilon_rel = movmean(raw_error, [window_size-1 0]);  % trailing moving average

    
    % Create a new figure
    fig = figure;
    hold on;

    % Plot the relative error (log-log scale)
    plot(1:length(results.Emean), epsilon_rel, '-', 'LineWidth', 2.0, ...
         'Color', [0.24, 0.64, 0.44]);

    % Set the y-axis to logarithmic scale
    set(gca, 'YScale', 'log');
    set(gca, 'XScale', 'log');  % Use linear scale for x-axis

    % Labeling the plot
    xlabel('Iterations', 'FontSize', 14);
    ylabel('\epsilon_{rel}', 'FontSize', 14);
    title('Relative Energy Error (Sliding Window Average over 10 iterations)', 'FontSize', 16, 'FontWeight', 'bold');

    % Customize the appearance similar to the attached figure
    set(gca, 'FontSize', 12);  % Adjust font size of the axes
    grid on;  % Add gridlines

    % Adjust the x-axis scale for better visualization if necessary
    xlim([1, length(results.Emean)]);
    % set(gca, 'XScale', 'log');  % Use logarithmic scale for x-axis if appropriate

    % Box around the plot for better aesthetics
    box on;

    % Add dashed line for some threshold/error reference if needed
    yline(1e-4, '--k', 'LineWidth', 1.5, 'Label', 'Threshold', 'LabelHorizontalAlignment', 'right');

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
                   ['Rel Error: ', sprintf('%.2e ± %.2e', rel_error_mean, rel_error_sigma)], ...
                   ['Qubits: ', num2str(graph.nv)], ...  
                   ['Time Elapsed: ', time_str, ' s'], ...
                   ['Sample Size: ', num2str(params.NT)], ...
                   ['Timestamp: ', char(params.run_timestamp)]}, ...
        'FontSize', 12, 'EdgeColor', 'none', 'BackgroundColor', 'none', 'Interpreter', 'none');
    

    hold off;
end
