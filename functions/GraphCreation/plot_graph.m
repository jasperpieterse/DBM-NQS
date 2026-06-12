function plot_graph(W, graphStruct)
    % Create the graph
    g = graph(W);

    % Create a new figure
    fig = figure('Name', 'Graph Visualization', 'NumberTitle', 'off', 'visible','off');

    % Create a color array for the nodes
    nodeColors = repmat([0.8, 0.8, 0.8], graphStruct.num_pbits, 1); % Default color (light grey)

    % Color nodes based on layers
    if isfield(graphStruct, 'layers') && ~isempty(graphStruct.layers)
        for i = 1:length(graphStruct.layers)
            layer = graphStruct.layers{i}; % Access each layer

            % Color based on the layer index
            if i == 1 % Visible nodes (first layer)
                nodeColors(layer, :) = repmat([0, 1, 0], numel(layer), 1); % Green
            elseif i == 2 % Hidden nodes (second layer)
                nodeColors(layer, :) = repmat([1, 0.5, 0], numel(layer), 1); % Orange
            elseif i == 3 % Deep nodes (third layer)
                nodeColors(layer, :) = repmat([0.5, 0, 0.5], numel(layer), 1); % Purple
            end
        end
    else
        error('Graph structure does not contain layers information.');
    end

    % Plot the graphStruct with colored nodes
    p = plot(g, 'NodeLabel', 1:graphStruct.num_pbits, 'LineWidth', 2, ...
        'MarkerSize', 6, 'NodeFontSize', 8, 'NodeColor', nodeColors, ...
        'NodeLabelColor', 'blue', 'NodeFontWeight', 'bold');

    % Add title using the model name from graphStruct, escaping the underscore
    title(sprintf('%s Graph with Visible, Hidden, and Deep Nodes', strrep(graphStruct.name, '_', '\_')));

    % Create legend for the node types
    hold on; % Keep the plot to add legend markers

    % Plot invisible points to use in the legend with the same colors
    plot(NaN, NaN, 'o', 'MarkerSize', 8, 'MarkerEdgeColor', [0, 1, 0], 'MarkerFaceColor', [0, 1, 0]); % Visible nodes
    plot(NaN, NaN, 'o', 'MarkerSize', 8, 'MarkerEdgeColor', [1, 0.5, 0], 'MarkerFaceColor', [1, 0.5, 0]);   % Hidden nodes
    plot(NaN, NaN, 'o', 'MarkerSize', 8, 'MarkerEdgeColor', [0.5, 0, 0.5], 'MarkerFaceColor', [0.5, 0, 0.5]); % Deep nodes

    % Add the legend
    legend('Graph', 'Visible Nodes', 'Hidden Nodes', 'Deep Nodes', 'Location', 'best');

    % Create a text string with graphStruct properties
    layerInfo = arrayfun(@(i) sprintf('Layer %d: %d', i + 1, numel(graphStruct.layers{i})), ...
        1:length(graphStruct.layers), 'UniformOutput', false);
    layerInfoText = strjoin(layerInfo, '\n');
    
    propertiesText = sprintf(['Graph: %s\n' ...
        'Graph size: %d\n' ...
        '%s\n' ...
        'Number of colors: %d\n' ...
        'Max degree: %d\n' ...
        'Number of Parameters: %d\n' ...
        'Graph density: %.2f%%'], ...
        strrep(graphStruct.name, '_', '\_'), ...
        numnodes(g), ...
        layerInfoText, ...
        graphStruct.numColors, ...
        graphStruct.max_num_neighbors, ...
        graphStruct.num_params, ...
        graphStruct.density * 100);

    % Add a text box with the properties
    annotation(fig,'textbox', [0.15, 0.75, 0.1, 0.1], 'String', propertiesText, 'FitBoxToText', 'on', ...
        'BackgroundColor', 'white', 'FontSize', 10, 'EdgeColor', 'black');

    hold off; % Release the plot

    % Save the plot
    plot_file = fullfile(graphStruct.path_to_graph, 'graph_visualization.fig');
    savefig(fig, plot_file);
end
