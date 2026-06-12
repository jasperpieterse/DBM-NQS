function colors = dsatur(G)
% 
% % original one that worked
% 
%     n = size(G, 1); % Number of nodes
%     colors = zeros(n, 1); % Initialize colors array
%     distinctColors = cell(n, 1); % Cell array to store sets of distinct colors for each node
% 
%     % Initialize distinctColors with empty sets
%     for i = 1:n
%         distinctColors{i} = [];
%     end
% 
%     % If no nodes are initially colored, start with the highest degree node
%     if all(colors == 0)
%         degrees = sum(G, 2); % Sum of rows gives the degree
%         [~, node] = max(degrees);
%         colors(node) = 1; % Color the highest degree node with color 1
%         for neighbor = find(G(node, :))
%             distinctColors{neighbor} = unique([distinctColors{neighbor}, 1]);
%         end
%     end
% 
%     % Main DSATUR loop
%     while any(colors == 0)
%         saturation = zeros(n, 1); % Reset saturation
% 
%         % Update distinct colors for each colored node's neighbors
%         for i = find(colors > 0)'
%             for neighbor = find(G(i, :))
%                 distinctColors{neighbor} = unique([distinctColors{neighbor}, colors(i)]);
%             end
%         end
% 
%         % Calculate saturation for uncolored nodes
%         for i = 1:n
%             if colors(i) == 0
%                 saturation(i) = numel(distinctColors{i});
%             end
%         end
% 
%         % Select node with highest saturation, tie-break by degree
%         maxSaturation = max(saturation);
%         candidates = find(saturation == maxSaturation);
%         degrees = sum(G, 2); % Update degrees in case it's needed for tie-breaking
%         if numel(candidates) > 1
%             [~, idx] = max(degrees(candidates));
%             node = candidates(idx);
%         else
%             node = candidates(1);
%         end
% 
%         % Find the smallest color not used by its neighbors
%         neighborColors = [distinctColors{node}];
%         newColor = 1;
%         while any(neighborColors == newColor)
%             newColor = newColor + 1;
%         end
%         colors(node) = newColor; % Assign new color
%     end
% end
% % 
% improved one
    G = abs(sign(G));
    n = size(G, 1); % Number of nodes
    colors = zeros(n, 1); % Color assignment for each vertex
    degrees = sum(G, 2); % Degree of each node
    saturation = zeros(n, 1); % Saturation of each node

    % Initialize list of distinct colors for each node
    distinctColors = cell(n, 1);
    for i = 1:n
        distinctColors{i} = false(1, n + 1); % Extend to n+1 to prevent overflow
    end

    % Start with the highest degree node if no nodes are colored
    [~, node] = max(degrees);
    currentColor = 1;
    colors(node) = currentColor;

    % Update the initial color for the highest degree node's neighbors
    for neighbor = find(G(node, :))
        distinctColors{neighbor}(currentColor) = true;
        saturation(neighbor) = 1; % Initially, one distinct color among neighbors
    end

    % Main loop to assign colors to all nodes
    while any(colors == 0)
        % Select the uncolored node with the highest saturation (break ties by degree)
        maxSaturation = max(saturation.*(colors == 0)); % Consider only uncolored nodes
        candidates = find(saturation == maxSaturation & colors == 0);
        if numel(candidates) > 1
            [~, idx] = max(degrees(candidates));
            node = candidates(idx);
        elseif numel(candidates) == 1
            node = candidates(1);
        else
            error('No uncolored candidates found, possible logical error in code.');
        end

        % Find the smallest available color for the node
        availableColors = find(~distinctColors{node}, 1);
        if isempty(availableColors)
            currentColor = currentColor + 1;
            colors(node) = currentColor;
        else
            colors(node) = availableColors;
        end

        % Update distinct colors and saturation for neighbors
        for neighbor = find(G(node, :))
            if ~distinctColors{neighbor}(colors(node))
                distinctColors{neighbor}(colors(node)) = true;
                saturation(neighbor) = saturation(neighbor) + 1;
            end
        end
    end
end

