%% Compute equivalent RBM and DBM parameters
function [num_hiddens_rbm] = compute_equivalent_rbm(num_visible, num_connections)
    % For an RBM with nv visible and nh hidden units:
    % - Number of weights = nv * nh (fully connected between layers)
    % - Number of biases = nv + nh
    % - Total parameters = nv * nh + nv + nh = (nv + 1) * nh + nv
    
    % Given the total number of parameters (num_connections) and visible units (num_visible),
    % solve for nh:
    % num_connections = (num_visible + 1) * nh + num_visible
    % num_connections - num_visible = (num_visible + 1) * nh
    % nh = (num_connections - num_visible) / (num_visible + 1)
    
    num_hiddens_rbm = ceil((num_connections - num_visible) / (num_visible + 1));
    
    % Verify the solution
    total_params = num_visible * num_hiddens_rbm + num_visible + num_hiddens_rbm;
    fprintf('Equivalent RBM with %d visible and %d hidden units has %d total parameters\n', ...
            num_visible, num_hiddens_rbm, total_params);
end

function [num_hiddens_dbm] = compute_equivalent_dbm(num_visible, num_connections)
    % For a DBM with nv visible units and equal numbers (nh) of hidden and deep units:
    % - Number of weights between visible-hidden = nv * nh
    % - Number of weights between hidden-deep = nh * nh
    % - Number of biases = nv + nh + nh (visible + hidden + deep)
    % - Total parameters = nv * nh + nh * nh + nv + 2*nh
    %                   = nh^2 + (nv + 2)*nh + nv
    
    % This forms a quadratic equation: nh^2 + (nv + 2)*nh + (nv - num_connections) = 0
    % Use quadratic formula: nh = [-b ± sqrt(b^2 - 4ac)] / 2a
    % where a = 1, b = (nv + 2), c = (nv - num_connections)
    
    a = 1;
    b = num_visible + 2;
    c = num_visible - num_connections;
    
    % We want the positive root since number of units can't be negative
    num_hiddens_dbm = ceil((-b + sqrt(b^2 - 4*a*c)) / (2*a));
    
    % Verify the solution
    total_params = num_visible * num_hiddens_dbm + num_hiddens_dbm * num_hiddens_dbm + ...
                  num_visible + 2 * num_hiddens_dbm;
    fprintf('Equivalent DBM with %d visible units and %d hidden/deep units has %d total parameters\n', ...
            num_visible, num_hiddens_dbm, total_params);
end