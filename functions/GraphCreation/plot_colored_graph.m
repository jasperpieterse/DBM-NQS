function plot_colored_graph(target, graphStruct, colorMap)
    % DSATUR Colored Graph Plotting Function.
    % Inputs:
    %   target: adjacency matrix
    %   graphStruct: Structure containing graph properties

    % Store graph properties
    g = graph(target);
    uniqueColors = unique(colorMap);
    numColors = numel(uniqueColors);

    % Create a colormap to assign distinct colors to each unique value in colorMap
    cmap = hsv(numColors); % Use 'hsv' colormap with as many colors as required

    % Assign colors to nodes based on their color in the colorMap
    nodeColors = zeros(size(target, 1), 3); % Preallocate color array
    for i = 1:numColors
        nodeColors(colorMap == uniqueColors(i), :) = repmat(cmap(i, :), sum(colorMap == uniqueColors(i)), 1);
    end

    % Create a new figure
    fig = figure('Name', 'DSATUR Colored Graph', 'NumberTitle', 'off', 'visible','off');

    % Plot the graph with DSATUR-colored nodes
    plot(g, 'NodeLabel', 1:size(target, 1), 'LineWidth', 2, ...
        'MarkerSize', 6, 'NodeFontSize', 8, 'NodeColor', nodeColors, ...
        'NodeLabelColor', 'black', 'NodeFontWeight', 'bold');

    % Add title
    title('Graph Coloring Visualization');

    % Create a legend showing the different color groupings
    hold on;
    % Plot invisible points to use in the legend for each color
    legendEntries = cell(1, numColors + 1);
    legendEntries{1} = 'Graph';
    for i = 1:numColors
        plot(NaN, NaN, 'o', 'MarkerSize', 8, 'MarkerEdgeColor', cmap(i, :), 'MarkerFaceColor', cmap(i, :));
        legendEntries{i+1} = sprintf('Color %d', uniqueColors(i));
    end
    % Add the legend
    legend(legendEntries, 'Location', 'bestoutside');

    % Create a text string with graphStruct properties
    layerInfo = arrayfun(@(i) sprintf('Layer %d: %d', i + 1, numel(graphStruct.layers{i})), ...
        1:length(graphStruct.layers), 'UniformOutput', false);
    layerInfoText = strjoin(layerInfo, '\n');
    
    propertiesText = sprintf(['Graph: %s\n' ...
        'Graph size: %d\n' ...
        '%s\n' ...
        'Number of colors: %d\n' ...
        'Max degree: %d\n' ...
        'Number of Parameters: %d%%\n' ...
        'Graph density: %.2f'], ...
        strrep(graphStruct.name, '_', '\_'), ...
        graphStruct.num_pbits, ...
        layerInfoText, ...
        graphStruct.numColors, ...
        graphStruct.max_num_neighbors, ...
        graphStruct.num_params, ...
        graphStruct.density * 100);

    % Add a text box with the properties
    annotation('textbox', [0.15, 0.75, 0.1, 0.1], 'String', propertiesText, 'FitBoxToText', 'on', ...
        'BackgroundColor', 'white', 'FontSize', 10, 'EdgeColor', 'black');

    hold off;

    % Save the plot
    plot_file = fullfile(graphStruct.path_to_graph, 'dsatur_colored_graph.fig');
    savefig(fig, plot_file);

end