function plot_layered_graph(W, graphStruct)
    layers = graphStruct.layers;
    
    % Create the layered graph visualization
    G = graph(W);
    
    % Define node positions for improved layered layout
    pos = zeros(graphStruct.num_pbits, 2);
    layer_spacing = 5;  % Vertical distance between layers
    
    % Increase spacing for smaller layers
    node_spacing = zeros(1, length(layers));
    for i = 1:length(layers)
        if length(layers{i}) > 50
            node_spacing(i) = 0.7;  % Regular spacing for large layers
        else
            node_spacing(i) = 10;   % Increased spacing for smaller layers
        end
    end
    
    % Define colors as cell array of hex codes
    layer_colors = {'#FF6F61', '#6B5B95', '#88B04B', '#F7CAC9', '#92A8D1'};
    
    % Convert hex colors to RGB triplets
    rgb_colors = zeros(length(layer_colors), 3);  % Preallocate for speed
    for i = 1:length(layer_colors)
        hex_color = layer_colors{i};
        rgb_colors(i, :) = sscanf(hex_color(2:end), '%2x%2x%2x', [1, 3]) / 255;
    end

    % Assign positions for each layer
    for i = 1:length(layers)
        layer = layers{i};
        x_positions = i * layer_spacing * ones(1, length(layer));  % Align layers vertically
        y_positions = linspace(0, length(layer) * node_spacing(i), length(layer));  % Spread out nodes horizontally
        pos(layer, 1) = x_positions;
        pos(layer, 2) = y_positions;
    end
    
    % Assign color to nodes based on the layer they belong to
    node_colors = zeros(graphStruct.num_pbits, 3);
    for i = 1:length(layers)
        layer = layers{i};
        node_colors(layer, :) = repmat(rgb_colors(i, :), length(layer), 1);
    end
    
    % Create a new figure
    fig = figure('Name', 'Layered Graph', 'NumberTitle', 'off');

    % Plot the layered graph
    plot(G, 'XData', pos(:, 1), 'YData', pos(:, 2), ...
         'NodeColor', node_colors, 'MarkerSize', 6, ...
         'EdgeColor', [0.4, 0.4, 0.4], 'LineWidth', 0.2, ...
         'EdgeAlpha', 0.3,'NodeLabel', {}, 'HandleVisibility', 'off');

    % Add title
    title(sprintf('%s Layered Representation', strrep(graphStruct.name, '_', '-')), ...
      'FontSize', 22, 'FontWeight', 'bold','FontName', 'Helvetica');
    
    propertiesText = sprintf(['P-bits: %d\n' ...
        'Parameters: %d\n' ...
        'Density: %.2f %%\n'], ...
        graphStruct.num_pbits, ...
        graphStruct.num_params, ...
        graphStruct.density * 100);

    % Add a text box with the properties
    annotation(fig, 'textbox', [0.14, 0.72, 0.2, 0.2], ...
               'String', propertiesText, 'FitBoxToText', 'on', ...
               'BackgroundColor', [1 1 1], 'FontSize', 14, 'EdgeColor', 'None', ...
               'FontName', 'Helvetica');

    % Optional legend for layers with node counts
    hold on;
    for i = 1:length(layers)
        % Count nodes in the current layer
        num_nodes = numel(layers{i});
        
        % Add dummy scatter plot for legend
        scatter(nan, nan, 100, rgb_colors(i, :), 'filled', ...
                'DisplayName', sprintf('Layer %d (%d nodes)', i, num_nodes));
    end
    legend('Location', 'northeast','FontName', 'Helvetica','FontSize', 14);
    hold off;

    % Remove ticks from axes
    ax = gca;
    ax.XTick = [];
    ax.YTick = [];

    % Add padding
    % axis padded;
    



    plot_file = fullfile(graphStruct.path_to_graph, sprintf('layered_graph.fig'));

    
    % Save the layered graph plot
    savefig(fig, plot_file);

end