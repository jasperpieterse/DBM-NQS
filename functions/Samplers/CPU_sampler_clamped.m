function [ratio] = CPU_sampler_clamped(J, h, colorMap, graph, params, m_init, unclamped_node, num_clamped_samples)
% Computes the transition probability p(v'|v) that state v transitions into v' due to a single spin flip
% of the unclamped node using Gibbs sampling.
    
% m_init: initial FULL state of the network
% unclamped_node: index of the unclamped node
% num_clamped_samples: number of samples to take

    % Initialize pbits and placeholders
    num_pbits = size(h, 1);
    m = m_init; 
    m_unclamped = zeros(num_clamped_samples, 1); % Store the unclamped node's state for each sample
    x = zeros(num_pbits, 1);  % Weighted sum placeholder for each bit

    % Define update order based on colorMap
    Groups = cell(max(colorMap), 1);  % Group nodes by color
    for color = 1:max(colorMap)
        groupNodes = find(colorMap == color);  % Assign nodes with the same color to a group

        % Exclude nodes that are in graph.visIndices unless it is the unclamped_node
        groupNodes = groupNodes(~ismember(groupNodes, graph.visIndices) | groupNodes == unclamped_node);
        Groups{color} = groupNodes;
    end

    % Sampling process
    for ii = 1:num_clamped_samples
        for groupIdx = length(Groups):-1:1  
            groupNodes = Groups{groupIdx};
            % Compute weighted sum (input to each pbit)
            x(groupNodes) = params.beta * (J(groupNodes, :) * m + h(groupNodes));
            % Update pbits using stochastic sampling
            m(groupNodes) = sign(tanh(x(groupNodes)) - 2 * rand(length(groupNodes), 1) + 1);
        end
        m_unclamped(ii) = m(unclamped_node);
    end

    target = m_init(unclamped_node);

    flip_count = sum(m_unclamped == -target);
    same_count = sum(m_unclamped ==  target);

    alpha = 1;                     % Laplace smoothing
    ratio = (flip_count + alpha) / (same_count + alpha);
    end







% function [ratio, m_out] = CPU_sampler_clamped(J, h, colorMap, graph, params, m_init, unclamped_node, num_clamped_samples)
% % Computes the transition probability p(v'|v) that state v transitions into v' due to a single spin flip
% % of the unclamped node using Gibbs sampling.
    
% % m_init: initial FULL state of the network
% % unclamped_node: index of the unclamped node
% % num_clamped_samples: number of samples to take

%     % Initialize pbits and placeholders
%     num_pbits = size(h, 1);
%     m = m_init; 
%     m_unclamped = zeros(num_clamped_samples, 1); % Store the unclamped node's state for each sample
%     x = zeros(num_pbits, 1);  % Weighted sum placeholder for each bit

%     % Define update order based on colorMap
%     Groups = cell(max(colorMap), 1);  % Group nodes by color
%     for color = 1:max(colorMap)
%         groupNodes = find(colorMap == color);  % Assign nodes with the same color to a group

%         % Exclude nodes that are in graph.visIndices unless it is the unclamped_node
%         groupNodes = groupNodes(~ismember(groupNodes, graph.visIndices) | groupNodes == unclamped_node);
%         Groups{color} = groupNodes;
%     end

%     % Burn-in phase
%     num_burn_in = 10;
%     for ii = 1:num_burn_in
%         for groupIdx = length(Groups):-1:1  
%             groupNodes = Groups{groupIdx};
%             % Compute weighted sum (input to each pbit)
%             x(groupNodes) = params.beta * (J(groupNodes, :) * m + h(groupNodes));
%             % Update pbits using stochastic sampling
%             m(groupNodes) = sign(tanh(x(groupNodes)) - 2 * rand(length(groupNodes), 1) + 1);
%         end
%     end
    
%     % Sampling process
%     gap = 1;
%     for ii = 1:num_clamped_samples
%         for jj = 1:gap % Sweeps between samples
%             for groupIdx = length(Groups):-1:1 % Updates visible layer LAST
%             % for groupIdx = 1:length(Groups):1    % Updates visible layer FIRST
%                 groupNodes = Groups{groupIdx};
%                 % Compute weighted sum (input to each pbit)
%                 x(groupNodes) = params.beta * (J(groupNodes, :) * m + h(groupNodes));
%                 % Update pbits using stochastic sampling
%                 m(groupNodes) = sign(tanh(x(groupNodes)) - 2 * rand(length(groupNodes), 1) + 1);
%             end
%         end
%         m_unclamped(ii) = m(unclamped_node);
%     end


%     f = sum(m_unclamped == -m_init(unclamped_node));
%     s = sum(m_unclamped ==  m_init(unclamped_node));
%     alpha = 1;                    
%     ratio = (f + alpha) / (s + alpha);

%     % Return final full state with the same initial visible state
%     m(graph.visIndices) = m_init(graph.visIndices);
%     m_out = m;

%     end