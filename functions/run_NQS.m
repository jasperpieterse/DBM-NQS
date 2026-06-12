function [results] = run_NQS(W, colorMap, graph, params, results)
    % Notation (code -> thesis): W = binary adjacency mask (NOT the weights);
    % JJ = learned weight matrix (thesis W, W'); hh = bias vector (thesis a,b,c);
    % mm = sampled spin configs (sigma, h, d). See README "Notation".

    % Initialize weights
    hh = params.bias_init * randn(graph.num_pbits, 1);
    JJ = params.coupling_init * randn(graph.num_pbits, graph.num_pbits);

    % load("jj.mat", "JJ");   
    JJ = (JJ + JJ') / 2;
    JJ = sparse(JJ .* W); % Mask with adjacency matrix


    % Identify non-zero connections in W
    [rows, cols] = find(triu(W));

    % Start the main simulation loop
    disp("Starting Run...")
    total_start_time = tic;

    num_pbits = size(hh, 1);
    m_init = sign(2 * rand(num_pbits, 1) - 1);  % Random Bipolar initialization (-1, 1)

    for iter = 1:params.maxIter
        iteration_start_time = tic;

        % Generate samples 
        mm = CPU_sampler(JJ, hh, colorMap, params, m_init);
        m_init = mm(:,end);

        % Compute derivatives and probabilities
        if params.Ok == 0
            [pall, Ok, dict] = get_pall_and_Ok(mm, graph, params, rows, cols);
        elseif params.Ok == 1
            if isfield(graph, 'deepIndices')
                [pall, Ok, dict] = get_pall_and_Ok_exact_DBM(JJ, hh, rows, cols, mm, graph, params);
            else
                [pall, Ok, dict] = get_pall_and_Ok_exact_RBM(JJ, hh, mm, graph, params);
            end
        end

        if params.eloc == 3
            % Create a LUT for z_j(v,d) for each sample (v,d) and store in a dictionary
            [visToVdMap, zj_all] = get_zj_dict(mm, graph, params, JJ, hh);
        end

        % Compute local energies
        if params.eloc == 0
            elocs = get_eloc_naive(dict, params, graph, pall);
        elseif params.eloc == 1
            if isfield(graph, 'deepIndices')
                elocs = get_eloc_exact_DBM(dict, graph, params, JJ, hh);
            else
                elocs = get_eloc_exact_RBM(dict, JJ, hh, params, graph);
            end
        elseif params.eloc == 2
            elocs = get_eloc_CSFull(dict, params, graph, m_init, JJ, hh, colorMap);
        elseif params.eloc == 3
            [elocs, ratios] = get_eloc_DSA(dict, visToVdMap, zj_all, graph, params, JJ, hh);
        end

        % Perform optimization step
        [JJ, hh, Emean, grad] = perform_optimization_step(graph, params, dict, pall, Ok, elocs, JJ, hh, iter, rows, cols);

        iteration_total_time = toc(iteration_start_time);

        % V-score stuff
        varE = var(elocs); %perhaps need to normalize as well? 
        E_inf = 1;
        Vscore = (graph.num_pbits * varE) / (Emean - E_inf)^2;

        % Update and save results
        results = update_and_save_results(results, Emean, grad, Vscore, JJ, hh, params, iter, total_start_time, iteration_total_time);

        % Clear dictionary for next iteration
        remove(dict, keys(dict));

        % Display progress and percentages if display_time is true
        fprintf('Iter = %d, energy = %f, |grad| = %f, time: %.2f sec\n', iter, Emean, norm(grad), iteration_total_time);

    end

    % Total elapsed time for all iterations
    total_time = toc(total_start_time);
    fprintf('Total elapsed time: %.2f seconds (%.2f minutes)\n', total_time, total_time / 60);

end

% ===== HELPER FUNCTIONS =====




function [pall, Ok, dict] = get_pall_and_Ok(mm, graph, params, rows, cols)
    % Create lookup table and initialize placeholders
    dict = containers.Map('KeyType', 'char', 'ValueType', 'int32'); % Lookup table: each state (key) gets assigned an index (value)
    pall = zeros(params.NT, 1); % The distribution the sampler samples: |Ψ|^2
    Ok = zeros(params.NT, graph.num_params); % The sampled gradients w.r.t graph

    % Loop through samples and store derivatives and empirical probabilities
    newIndx = 1;
    for ii = 1:params.NT
        row_str = num2str(mm(graph.visIndices, ii)'); % convert state to string

        % If it is a new key, then assign the current index and increment the index for the next new key
        if ~isKey(dict, row_str)
            dict(row_str) = newIndx;
            pall(newIndx) = 1;
            
            bias_deriv = 0.5 * mm(:, ii)';  % Derived from Ok = d/dh ln(psi)
            weight_deriv = 0.5 * mm(rows, ii) .* mm(cols, ii); % Derived from Ok = d/dJ ln(psi)
            
            Ok(newIndx, :) = [bias_deriv, weight_deriv'];
            newIndx = newIndx + 1;

        else %If it is already a key, just increment the corresponding row in probability and Ok
            pall(dict(row_str)) = pall(dict(row_str)) + 1;

            bias_deriv =  0.5 * mm(:, ii)';
            weight_deriv = 0.5 * mm(rows, ii) .* mm(cols, ii);
            Ok(dict(row_str), :) = Ok(dict(row_str), :) + [bias_deriv, weight_deriv'];
        end
    end
    
    % Normalize the sampled O_k
    keySet = keys(dict);
    for ii = 1:length(keySet)
        rowIndex = dict(keySet{ii});
        Ok(rowIndex, :) = Ok(rowIndex, :) / pall(rowIndex);
    end

    % Normalize the empirical probabilities (Q(s)) 
    pall = pall / sum(pall); 
end


function [pall, Ok, dict] = get_pall_and_Ok_exact_RBM(JJ, hh, mm, graph, params)
    % Create lookup table and initialize placeholders
    dict = containers.Map('KeyType', 'char', 'ValueType', 'int32'); % Lookup table: each state (key) gets assigned an index (value)
    pall = zeros(params.NT, 1); % The distribution the sampler samples: |Ψ|^2
    Ok = zeros(params.NT, graph.num_params); % The sampled gradients w.r.t graph
    
    % Loop through samples and store derivatives and empirical probabilities
    newIndx = 1;
    for ii = 1:params.NT
        row_str = num2str(mm(graph.visIndices, ii)'); % convert state to string

        % If it is a new key, then assign the current index and increment the index for the next new key
        if ~isKey(dict, row_str)
            dict(row_str) = newIndx;
            pall(newIndx) = pall(newIndx) + 1;
            Ok(newIndx,:) = DerLog(mm(graph.visIndices,ii),graph.nh,graph.nv,hh(graph.hidIndices),JJ(graph.visIndices,graph.hidIndices));
            newIndx = newIndx + 1;

        else %If it is already a key, just increment the corresponding row in probability and skip the gradient
            pall(dict(row_str)) = pall(dict(row_str)) + 1;

        end
    end

    % Don't normalize Ok, since it is already normalized in exact form
    % Normalize the empirical probabilities (Q(s)) 
    pall = pall / sum(pall); 
end

function out = DerLog(m,nh,nv,b,W)
% Derivative of the log of the wavefunction with respect to the parameters
    thetap = 0.5*tanh(W'*m+b);
    out= [0.5*m' thetap' reshape(m* thetap',[nv*nh,1])'];
end

function [p_visible] = get_pall_exact(JJ, hh, graph)
    % Computes the exact marginalized distribution p(v) = sum_{h,d} p(v,h,d)

    num_total = graph.num_pbits;             % total number of bits (v + h + d)
    num_visible = length(graph.visIndices);  % number of visible units
    num_states = 2^num_total;                % total number of joint states
    num_vis_states = 2^num_visible;          % number of visible-only configurations

    p_joint = zeros(1, num_states);          % full joint distribution
    p_visible = zeros(1, num_vis_states);    % marginalized over hidden/driver

    for ii = 1:num_states
        % Construct full binary state
        state_bin = dec2bin(ii-1, num_total) - '0';
        state = 2 * state_bin - 1;  % bipolar {-1, +1}

        % Compute energy: E = - h^T s - s^T J s
        energy = - hh' * state' - state * JJ * state';
        p_joint(ii) = exp(-0.5 * energy);  % Boltzmann weight
    end

    % Normalize full joint distribution
    p_joint = p_joint / sum(p_joint);

    % Marginalize: sum over hidden/driver bits
    for ii = 1:num_states
        state_bin = dec2bin(ii-1, num_total) - '0';
        vis_bin = state_bin(graph.visIndices);
        vis_idx = bin2dec(char(vis_bin + '0')) + 1;
        p_visible(vis_idx) = p_visible(vis_idx) + p_joint(ii);
    end

end


function [pall, Ok, dict] = get_pall_and_Ok_exact_DBM(JJ, hh, rows, cols, mm, graph, params)
    % Create lookup table and initialize placeholders
    dict = containers.Map('KeyType', 'char', 'ValueType', 'int32'); % Lookup table: each state (key) gets assigned an index (value)
    pall = zeros(params.NT, 1); % The distribution the sampler samples: |Ψ|^2
    Ok = zeros(params.NT, graph.num_params); % The sampled gradients w.r.t graph

    % Collect the exact probabilties p(v,h,d) to compute O_k without sampling
    pall_exact = get_pall_exact(JJ, hh, graph);
    
    % Loop through samples and store derivatives and empirical probabilities
    newIndx = 1;
    for ii = 1:params.NT
        row_str = num2str(mm(graph.visIndices, ii)'); % convert state to string

        % If it is a new key, then assign the current index and increment the index for the next new key
        if ~isKey(dict, row_str)
            dict(row_str) = newIndx;
            pall(newIndx) = pall(newIndx) + 1;

            % Compute the Ok for the visible state once using the exact probabilities p(v,h,d)
            bin_state = num2str((mm(graph.visIndices, ii)' + 1)/2); % convert state to binary representation
            indx = bin2dec(bin_state) + 1; % Convert the string state ID back to its index in the probability array
            
            bias_deriv = 0.5 * mm(:, ii)' * pall_exact(indx);
            weight_deriv = 0.5 * mm(rows, ii) .* mm(cols, ii) * pall_exact(indx);
            
            Ok(newIndx, :) = [bias_deriv, weight_deriv'];

            newIndx = newIndx + 1;

        else %If it is already a key, just increment the corresponding row in probability and skip the gradient
            pall(dict(row_str)) = pall(dict(row_str)) + 1;

        end
    end

    % No need to normalize Ok, since it is already normalized in exact form
    % Normalize the empirical probabilities (Q(s)) 
    pall = pall / sum(pall); 
end



function [visToVdMap, zj_all] = get_zj_dict(mm, graph, params, JJ, hh)
    % Creates a Lookup Table for z_j = b_j + \sum_k W_jk v_k + \sum_k W_jk d_k for each j in the hidden layer and each sample (v,d) and returns the array of z_j value and a dictionary which maps the index of a visible state to the z_j value.
    zj_dict = containers.Map('KeyType', 'char', 'ValueType', 'int32');  
    zj_all = zeros(graph.nh, params.NT); % Store [z_1, z_2, ...] for each j in the hidden layer and each sample (v,d)

    visToVdMap = containers.Map('KeyType', 'char', 'ValueType', 'any'); % Map from visible state to (v,d) states
    
    Indices = [graph.visIndices, graph.deepIndices]; 
    newIndx = 1;

     % For each sample (v,d), store zj
    for ii = 1:params.NT
        state_str = num2str(mm(Indices, ii)'); % Full (v,d) state as string
        v_state_str = num2str(mm(graph.visIndices, ii)'); % Visible part

        if ~isKey(zj_dict, state_str)
            zj_dict(state_str) = newIndx;
            % Compute zj for all hidden units
            zj_all(graph.hidIndices, newIndx) = hh(graph.hidIndices) + ...
                JJ(graph.hidIndices, Indices) * mm(Indices, ii);
            newIndx = newIndx + 1;
        end

        % Store mapping from v to all matching (v,d) states
        if isKey(visToVdMap, v_state_str)
            visToVdMap(v_state_str) = [visToVdMap(v_state_str), zj_dict(state_str)];
        else
            visToVdMap(v_state_str) = zj_dict(state_str);
        end
    end
    zj_all = zj_all(:, 1:newIndx-1);
end

function [elocs, ratios] = get_eloc_naive(dict, params, graph, pall)
    keySet = keys(dict);
    elocs = zeros(1, length(keySet)); % placeholder for local energy of each state
    ratios = zeros(length(keySet), graph.nv); % placeholder for ratios p(v')/p(v)
    psi = sqrt(pall); % Obtain the wavefunction using Borns rule
    
    for vv = 1:length(keySet)
        % Convert the string state ID back to bipolar representation
        vIndex = dict(keySet{vv});
        v = str2num(keySet{vv})';
        
        % Compute H(v,v)*psi(v)/psi(v) = H(v,v) and store it in the cache
        eloc = -params.J * v' * circshift(v, -1) + sum(-params.h * v);
        
        % Add the H(v,v') part. v' are states connected by a single spin flip
        for ii = 1:graph.nv % Sum over all states connected by a single spin flip
            vflip = v;
            vflip(ii) = -vflip(ii); % flip the spin at the site ii
            vflip_str = num2str(vflip'); % Convert back to str
            ratio = 0; % placeholder for ratio sqrt(p(v')/p(v))

            if isKey(dict, vflip_str) % If the flipped state is an entry, add its contribution to the local energy
                vflipIndex= dict(vflip_str);
                ratio = psi(vflipIndex) / psi(vIndex);
                eloc = eloc + -params.Gamma * ratio;
            end
            ratios(vIndex, ii) = ratio; % Store the ratio sqrt(p(v')/p(v))
        end
        elocs(vIndex) = eloc;
    end
end



function [elocs, ratios] = get_eloc_exact_RBM(state_dict, JJ, hh, params, graph)
    keySet = keys(state_dict); 
    
    elocs = zeros(1,length(keySet)); % placeholder for local energy of each unique state (v)
    ratios = zeros(length(keySet), graph.nv); % placeholder for ratios p(v')/p(v)
    
    for jj = 1:length(keySet)
        v = str2num(keySet{jj})'; % Convert the index to it's stored bipolar representation
        visIndex = state_dict(keySet{jj}); % Get the index of the current visible state (v)

        % Compute H(v,v') * psi(v')/psi(v) = H(v,v) using analytic wavefunction ratio
        mel = [0; (-params.Gamma)*ones(graph.nv, 1)];  % Non-zero entries of the quantum Hamiltonian (column vector)
        connectors = 1:graph.nv;

        % Compute H(v,v)*psi(v)/psi(v) = H(v,v) and store it in the cache
        mel(1) = -params.J * v' * circshift(v, -1) + sum(-params.h * v);

        a = hh(graph.visIndices);
        b = hh(graph.hidIndices);
        W = JJ(graph.visIndices, graph.hidIndices);
        logvaldiffs = zeros(1,graph.nv+1);
        theta = W'*v+b;

        for ii = 1:1:length(connectors)
            thetap = theta -2*v(connectors(ii))*(W(connectors(ii),:).');
            logvaldiffs(ii+1) = logvaldiffs(ii+1) - 2*a(connectors(ii))*v(connectors(ii)) ...
                +sum(log(cosh(thetap))) -sum(log(cosh(theta)));
        end
        elocs(visIndex) = exp(0.5*logvaldiffs)*mel; % Store the local energy of the current visible state (v)
    end
end


function [elocs, ratios] = get_eloc_exact_DBM(state_dict, graph, params, JJ, hh)  
    % Computes Eloc and the ratios p(v')/p(v) exactly for a DBM
    % By summing over all the deep states (d) for each sampled visible state (v) 

    keySet = keys(state_dict); 
    elocs = zeros(1,length(keySet)); % placeholder for local energy of each unique state (v)
    ratios = zeros(length(keySet), graph.nv); % placeholder for ratios p(v')/p(v)
    Indices = [graph.visIndices, graph.deepIndices]; % Indices of (v,d)

    for ii = 1:length(keySet)
        % Convert the string state ID back to bipolar representation
        v = str2num(keySet{ii})';
        visIndex = state_dict(keySet{ii}); % Get the index of the current visible state (v)
        
        % Compute H(v,v)*psi(v)/psi(v) = H(v,v) and store it in the cache
        eloc = -params.J * v' * circshift(v, -1) + sum(-params.h * v);

        % Compute p(v) through analytical computation
        pv = 0; % placeholder for p(v)

        for jj = 1:2^graph.nd
            d = dec2bin(jj-1, graph.nd) - '0'; % Convert the deep state (d) to bipolar representation
            d = 2 * d - 1; % Convert to bipolar representation (-1, 1)
            s = [v; d']; % Concatenate the visible and deep states

            pv_d = 1; % placeholder for p(v,d)
            % Compute p(v,d) = \prod_j cosh(z_j(v,d)) [traced out hidden layer]
            for kk = graph.hidIndices
                zj = hh(kk) + JJ(kk, Indices) * s; % Compute z_j(v,d) = b_j + \sum_k W_jk v_k + \sum_k W_jk d_k
                pv_d = pv_d * cosh(zj);   
            end
            pv = pv + pv_d; % Add this deep states contribution to the total p(v) = \sum_d p(v,d)

        end

        % Add the H(v,v') part. v' are states connected by a single spin flip
        for flip_site = 1:graph.nv % Sum over all states connected by a single spin flip
            vflip = v;
            vflip(flip_site) = -vflip(flip_site); % flip the spin at the site ii

            % Compute p(v') through analytical computation
            pv_flip = 0; % placeholder for p(v')

            for jj = 1:2^graph.nd
                d = dec2bin(jj-1, graph.nd) - '0'; % Convert the deep state (d) to bipolar representation
                d = 2 * d - 1; % Convert to bipolar representation (-1, 1)
                s_flip = [vflip; d']; % Concatenate the visible and deep states

                pv_flip_d = 1; % placeholder for p(v,d)
                % Compute p(v,d) = \prod_j cosh(z_j(v,d)) [traced out hidden layer]
                for kk = graph.hidIndices
                    zj = hh(kk) + JJ(kk, Indices) * s_flip; % Compute z_j(v,d) = b_j + \sum_k W_jk v_k + \sum_k W_jk d_k
                    pv_flip_d = pv_flip_d * cosh(zj);   
                end
                pv_flip = pv_flip + pv_flip_d; % Add this deep states contribution to the total p(v) = \sum_d p(v,d)

            end

            ratio = sqrt(exp(-2 * hh(flip_site) * v(flip_site)) * pv_flip / pv); 
            eloc = eloc + -params.Gamma * ratio;

            ratios(visIndex, flip_site) = ratio; % Store the ratio sqrt(p(v')/p(v))
        end

    elocs(visIndex) = eloc;
    end
end


function [elocs, ratios] = get_eloc_CSFull(dict, params, graph, m_init, JJ, hh, colorMap)
    keySet = keys(dict);
    elocs = zeros(1, length(keySet)); % placeholder for local energy of each state
    ratios = zeros(length(keySet), graph.nv); % placeholder for ratios p(v')/p(v)

    hidden_indices = [graph.layers{2:end}]'; % Indices of the hidden nodes (excluding visible nodes)

    for vv= 1:length(keySet)
        % Convert the string state ID back to bipolar representation
        rowIndex = dict(keySet{vv});
        m = str2num(keySet{vv})';
        
        % Random State Initialization
        % m_hidden = sign(2 * rand(num_hidden, 1) - 1); % random bipolar (-1, 1)
        % m_current = [m; m_hidden];

        % Final-state Initialization
        m_current = [m; m_init(hidden_indices)];

        % Compute H(v,v)*psi(v)/psi(v) = H(v,v) and store it in the cache
        eloc = -params.J * m' * circshift(m, -1) + sum(-params.h * m);
        
        % Add the H(v,v') part
        for ii = 1:length(1:graph.nv)
            [ratio] = CPU_sampler_clamped(JJ, hh, colorMap, graph, params, m_current, ii, params.NT_clamped); % Get p(v'|v) 
            eloc = eloc +  -params.Gamma * sqrt(ratio); % sqrt to get psi(v')/psi(v)

            ratios(rowIndex, ii) = ratio; % Store the ratio p(v')/p(v)
        end
        elocs(rowIndex) = eloc;
    end
end

function [elocs, ratios] = get_eloc_DSA(state_dict, visToVdMap, zj_all, graph, params, JJ, hh)
    % Computes Eloc and the ratios p(v')/p(v) for a DBM using the log-sum-exp trick.
    % Instead of computing products of cosh values directly, we work in the logarithmic domain.
    %
    % Helper function: logsumexp is defined as a nested function below.
    
    keySetV = keys(state_dict); % The string representation of the sampled visible states (v)
    elocs = zeros(1, length(keySetV));
    ratios = zeros(length(keySetV), graph.nv);
    
    for vv = 1:length(keySetV)
        v_str = keySetV{vv};
        v = str2num(v_str)';  % Convert back to numeric representation
        visIndex = state_dict(v_str);
        
        % Compute local energy contribution from the visible part
        eloc = -params.J * v' * circshift(v, -1) + sum(-params.h * v);
        
        % Retrieve the indices corresponding to this visible state
        if isKey(visToVdMap, v_str)
            vdIndices = visToVdMap(v_str);
        else
            vdIndices = [];
        end
        
        % Compute log probabilities for p(v,d) using log(cosh) sum
        log_pvd_list = [];
        for idx = vdIndices
            zj = zj_all(:, idx);
            % Compute sum(log(cosh(z))) for hidden indices
            log_pvd = sum(log(cosh(zj(graph.hidIndices))));
            log_pvd_list(end+1) = log_pvd;
        end
        
        % Use log-sum-exp to get log p(v)
        if isempty(log_pvd_list)
            log_pv = -Inf;
        else
            log_pv = logsumexp(log_pvd_list);
        end
        
        % For each visible unit, compute the flipped probabilities in log domain
        for ii = 1:graph.nv
            log_pvflip_list = [];
            for idx = vdIndices
                zj = zj_all(:, idx);
                % For flipped state: subtract the contribution from the flipped visible unit
                log_pvflip = sum(log(cosh(zj(graph.hidIndices) - 2 * JJ(graph.hidIndices, ii) * v(ii))));
                log_pvflip_list(end+1) = log_pvflip;
            end
            
            % Compute log p(v' ) for the current visible unit flip
            if isempty(log_pvflip_list)
                log_pvflip = -Inf;
            else
                log_pvflip = logsumexp(log_pvflip_list);
            end
            
            % Combine with the visible bias term in the exponent:
            % ratio = sqrt(exp(-2*hh(ii)*v(ii)) * p(v')/p(v))
            % in the log domain, this is:
            % log_ratio = -2*hh(ii)*v(ii) + log_pvflip - log_pv,
            % so ratio = sqrt(exp(log_ratio))
            log_ratio = -2 * hh(ii) * v(ii) + log_pvflip - log_pv;
            ratio = sqrt(exp(log_ratio));
            
            % Update local energy and store ratio
            eloc = eloc - params.Gamma * ratio;
            ratios(visIndex, ii) = ratio;
        end
        
        elocs(visIndex) = eloc; 
    end

    % Nested helper function: logsumexp
    function s = logsumexp(log_vals)
        % Computes log(sum(exp(log_vals))) in a numerically stable way.
        max_val = max(log_vals);
        if isinf(max_val)
            s = -Inf;
        else
            s = max_val + log(sum(exp(log_vals - max_val)));
        end
    end
end



function [JJ, hh, Emean, grad] = perform_optimization_step(graph, params, dict, pall, Ok, elocs, JJ, hh, iter, rows, cols)
    % Trim the pall and Ok to the length of the keySet (number of unique states) to avoid unnecessary computations in the optimization step
    pall = pall(1:length(keys(dict)));
    Ok = Ok(1:length(keys(dict)), :);
    
    if params.optimizer == 0 % Stochastic Gradient Descent update
        [JJ, hh, Emean, grad] = sgd_update(graph, params, pall, Ok, elocs, JJ, hh, iter, rows, cols);
    elseif params.optimizer == 1 % Stochastic Reconfiguration update
        [JJ, hh, Emean, grad] = sr_update(graph, params, pall, Ok, elocs, JJ, hh, iter, rows, cols);
    elseif params.optimizer == 2 % MinSR update
        [JJ, hh, Emean, grad] = min_sr_update(graph, params, pall, Ok, elocs, JJ, hh, iter, rows, cols);
    end
    
    % gradient clipping
    if norm(grad) > 100
        grad = (100 / norm(grad)) * grad;
    end
end
    

%OPTIMIZERS

function [JJ, hh, Emean, grad] = sgd_update(graph, params, pall, Ok, elocs, JJ, hh, iter, rows, cols)
    Emean = elocs*pall; %<E_loc>
    mOk =  pall'*Ok; %<O_k>
    grad = (Ok'*(elocs'.*pall) - Emean*mOk'); % dE/dg = 2<Eloc Ok> - 2<Eloc><Ok>,

    hh = hh - params.eta(iter) * grad(1:graph.num_pbits);

    % Update weights for non-zero connections
    delta_weights = params.eta(iter) * grad(graph.num_pbits+1 :end);
    
    % Create a sparse matrix for the updates
    delta_JJ = sparse(rows, cols, delta_weights, graph.num_pbits, graph.num_pbits);
    
    % Since JJ is symmetric, ensure the updates are symmetric
    % delta_JJ = 0.5 * (delta_JJ + delta_JJ');
	delta_JJ =  (delta_JJ + delta_JJ');

    % Update JJ
    JJ = JJ - delta_JJ;
end



function [JJ, hh, Emean, grad] = sr_update(graph, params, pall, Ok, elocs, JJ, hh, iter, rows, cols)

    Emean = elocs * pall;  % Get <E_loc>
    mOk = pall' * Ok; % Get <O_k>

    Fg = Ok' * (elocs'.*pall) - Emean * mOk'; % <O_k*E_loc> - <E_loc><O_k'>
    Sgg = (Ok' * (Ok .* pall)) - mOk' * mOk; % <O_k* O_k'> - <O_k*><O_k'>. 

    lambda_p = max(params.lambda_0 * params.b0^iter, params.lambda_min); % Regularize the Hessian
    % Sgg = Sgg + diag(lambda_p * diag(Sgg)); % Add regularization λ_1 and λ_2
    Sgg = Sgg + diag(lambda_p * diag(Sgg) + 0.01); % Add regularization λ_1 and λ_2
    Sgg_inv  = pinv(Sgg);

    grad = Sgg_inv * Fg; % Compute the gradient 

    hh = hh - params.eta(iter) * grad(1:graph.num_pbits);

    % Update weights for non-zero connections
    delta_weights = params.eta(iter) * grad(graph.num_pbits+1 :end);
    
    % Create a sparse matrix for the updates
    delta_JJ = sparse(rows, cols, delta_weights, graph.num_pbits, graph.num_pbits);

    % Since JJ is symmetric, ensure the updates are symmetric
    %delta_JJ =  0.5 * (delta_JJ + delta_JJ');
    delta_JJ =  (delta_JJ + delta_JJ');

    % Update JJ
    JJ = JJ - delta_JJ;
end

% BASED ON "A simple linear algebra identity to optimize Large-Scale Neural Network Quantum State"

function [JJ, hh, Emean, grad] = min_sr_update(graph, params, pall, Ok, elocs, JJ, hh, iter, rows, cols)
    
    % SR update
    Emean = elocs * pall;              % <E_loc>
    mOk = pall' * Ok;                   % <O_k>

    % center Ok and E_loc
    Otilde = Ok - mOk;                  % [n × p]
    Ftilde = (elocs - Emean)';            % [n × 1]

    % diagonal sample weight matrix
    sqrt_p = sqrt(pall);               % [n × 1]

    % weighted centered Ok
    Obar = Otilde .* sqrt_p;           % [n × p]

    % weighted centered F
    Fbar = Ftilde .* sqrt_p;           % [n × 1]

    % build the n × n matrix M = I/λ + Obar Obarᵗ
    lambda_p = max(params.lambda_0 * params.b0^iter, params.lambda_min); % Regularize the Hessian
    M = Obar * Obar';   % [n × n]
    M = M + diag(lambda_p*diag(M)+0.01);  

    % solve: M y = Fbar
    y = M \ Fbar;                       % [n × 1]

    % reconstruct the gradient in parameter space
    grad = Obar' * y;                   % [p × 1]

    hh = hh - params.eta(iter) * grad(1:graph.num_pbits);

    % Update weights for non-zero connections
    delta_weights = params.eta(iter) * grad(graph.num_pbits+1 :end);
    
    % Create a sparse matrix for the updates
    delta_JJ = sparse(rows, cols, delta_weights, graph.num_pbits, graph.num_pbits);

    % Since JJ is symmetric, ensure the updates are symmetric
    %delta_JJ =  0.5 * (delta_JJ + delta_JJ');
    delta_JJ =  (delta_JJ + delta_JJ');

    % Update JJ
    JJ = JJ - delta_JJ;
end





function results = update_and_save_results(results, Emean, grad, Vscore, JJ, hh, params, iter, start_time, iteration_time)
    results.Emean(iter) = Emean;
    results.grad(iter) = norm(grad);
    results.Vscore(iter) = Vscore;
    results.iteration_times(iter) = iteration_time;
    results.min_energy = min(results.Emean);
    results.TimeElapsed = toc(start_time);
    results.abs_error = abs(results.min_energy - params.actual_energy);
    results.rel_error = results.abs_error / abs(params.actual_energy);
    results.final_iter = iter;
    results.final_JJ = JJ;
    results.final_hh = hh;
    save(params.results_file, 'results');
end

