function [samples] = CPU_sampler(J, h, colorMap, params, m_init)
% CPU_sampler: Samples from an arbitrary graph of pbits. Pbits are updated based on color groups using Gibbs sampling.
%
% Inputs:
%   - J: Sparse weight matrix (thesis: W, W'); connectivity is already baked in
%   - h: Bias vector (thesis: a, b, c)
%   - colorMap: Map assigning a color to each pbit for update ordering (max 5)
%   - params: Parameters (number of pbits, beta, NT, max_num_neighbors)
%
% Outputs:
%   - samples: Sampled states over NT iterations

    % Initialize parameters
    num_pbits = size(h, 1);
    
    % Initialize pbits and placeholders
    %m = sign(2 * rand(num_pbits, 1) - 1);  % Random Bipolar initialization (-1, 1)
    m = m_init;
    mm = zeros(num_pbits, params.NT);  % Stores all samples across NT iterations
    x = zeros(num_pbits, 1);  % Weighted sum placeholder for each bit

    % Define update order based on colorMap
    Groups = cell(max(colorMap), 1);  % Group nodes by color
    for color = 1:max(colorMap)
        Groups{color} = find(colorMap == color);  % Assign nodes with the same color to a group
    end
    
    % Sampling process
    for ii = 1:params.NT
        % Update pbits group by group according to their colors
        for groupIdx = length(Groups):-1:1 % Update visibles LAST
        % for groupIdx = 1:length(Groups):1 % Update visibles FIRST [breaks down]
            groupNodes = Groups{groupIdx};
            % Compute weighted sum (input to each pbit)
            x(groupNodes) = params.beta * (J(groupNodes, :) * m + h(groupNodes));
            % Update pbits using stochastic sampling
            m(groupNodes) = sign(tanh(x(groupNodes)) - 2 * rand(length(groupNodes), 1) + 1);
        end
        % Store the sampled state for the current iteration
        mm(:, ii) = m;
    end

    % Output the collected samples
    samples = mm;
end



