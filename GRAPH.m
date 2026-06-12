%% GRAPH.m - generate a Boltzmann-machine graph for the NQS simulations.
%
% Usage:
%   1. Set the parameters in the "Graph parameters" block below
%      (name, number of visible spins, architecture, layer sizes).
%   2. Run this script. It builds the graph, colors it for parallel Gibbs
%      updates, and saves graph.mat (W, h, graph, colorMap) in the repository
%      root and under Results/<name>/<nv>_Qubits/.
%   3. Run NQS.m to train on the saved graph.

clc;
clearvars;
close all;

% Add this script's folder and all subfolders to the MATLAB path.
addpath(genpath(fileparts(which(mfilename))));

%% ---- Graph parameters ----
graph = struct();
graph.name = '10_20_RBM'; % name of the graph (used for the Results folder)
graph.nv   = 10;          % number of visible units (spins)
graph_type = 'RBM';       % architecture: 'RBM', 'DBM', or 'FRBM' (sparse RBM)
nh = 20;                   % number of hidden units (RBM and DBM)
nd = 5;                   % number of deep units (DBM only)
nh_sparse = 160;          % number of hidden units (FRBM / sparse RBM)
k = 11;                   % visible-hidden connectivity (FRBM only)

%% ---- Build the graph ----
graph = prepare_results_folder(graph);

graph_types = struct( ...
    'RBM',  @() get_rbm_graph(nh, graph), ...
    'DBM',  @() get_dbm_graph(nh, nd, graph), ...
    'FRBM', @() get_sparse_rbm_graph(nh_sparse, graph.nv, k, graph));

if ~isfield(graph_types, graph_type)
    error('Invalid graph_type "%s". Choose ''RBM'', ''DBM'', or ''FRBM''.', graph_type);
end
[target, graph, colorMap] = graph_types.(graph_type)();

% Relabel the colors so that the visible layer is always color 1. The CPU
% samplers update one color group at a time, and several routines assume the
% visible units share the first color.
visible_color = colorMap(graph.layers{1}(1));   % color of the visible layer
nodes_with_color1        = find(colorMap == 1);
nodes_with_visible_color = find(colorMap == visible_color);
temp_label = -1;
colorMap(nodes_with_visible_color) = temp_label;
colorMap(nodes_with_color1)        = visible_color;
colorMap(colorMap == temp_label)   = 1;

% Record derived graph properties and save.
graph = update_graph_params(target, graph, colorMap);
save_graph_results(target, graph, colorMap, 'graph.mat');
plot_and_store_graphs(target, graph, colorMap);

disp('Graph generation complete.');
fprintf('This graph has %d parameters.\n', graph.num_params);

%% ---- Equivalent single-hidden-layer sizes (informational) ----
% For comparison, report how many hidden units an equivalent shallow RBM / DBM
% would need to reach the same parameter count.
num_hiddens  = ceil((graph.num_params - graph.nv) / (graph.nv + 1));
total_params = graph.nv * num_hiddens + graph.nv + num_hiddens;
fprintf('Equivalent RBM: %d visibles and %d hiddens has %d total parameters.\n', ...
        graph.nv, num_hiddens, total_params);

a = 1;
b = graph.nv + 2;
c = graph.nv - graph.num_params;
num_hiddens  = floor((-b + sqrt(b^2 - 4*a*c)) / (2*a));  % positive root
total_params = graph.nv * num_hiddens + num_hiddens^2 + graph.nv + 2 * num_hiddens;
fprintf('Equivalent DBM: %d visibles, %d hiddens & deeps has %d total parameters.\n', ...
        graph.nv, num_hiddens, total_params);


%% ---- Helper functions ----
function graph = prepare_results_folder(graph)
    base_dir = 'Results';
    graph.path_to_graph = sprintf('%s/%s/%d_Qubits', base_dir, graph.name, graph.nv);
    if ~exist(graph.path_to_graph, 'dir')
        mkdir(graph.path_to_graph);
    end
end

function graphStruct = update_graph_params(target, graphStruct, colorMap)
    g = graph(target);  % Call MATLAB's graph function
    graphStruct.max_num_neighbors = max(degree(g));
    graphStruct.density = numedges(g) / (numnodes(g) * (numnodes(g) - 1) / 2);
    graphStruct.num_params = numedges(g) + numnodes(g); % Weights + biases
    graphStruct.numColors = numel(unique(colorMap));
end

function plot_and_store_graphs(W, graph, colorMap)
    plot_graph(W, graph);
    plot_colored_graph(W, graph, colorMap);
    plot_layered_graph(W, graph);
    fprintf('Plots stored in %s.\n', graph.path_to_graph);
end

function save_graph_results(W, graph, colorMap, filename)
    h = zeros(1, length(W)); % Initialize biases
    % Save in main directory for other scripts to access
    save(filename, 'W', 'h', 'graph', 'colorMap');
    % Store in the specified folder for future reference
    save(fullfile(graph.path_to_graph, filename), 'W', 'h', 'graph', 'colorMap');
    fprintf('Graph successfully generated and stored in %s.\n', graph.path_to_graph);
end


%% For the BM models, the index order is straightforward
function [target,graph,colorMap] = get_rbm_graph(nh, graph)
    nv = graph.nv;
    graph.visIndices = 1:nv;
    graph.hidIndices = nv+1 : nv+nh;
    target = [zeros(nv, nv), ones(nv, nh); ones(nh, nv), zeros(nh, nh)];
    graph.nh = nh;
    graph.num_pbits = size(target, 1);

    % Define layers structure
    graph.layers = {graph.visIndices, graph.hidIndices};
    graph.num_layers = numel(graph.layers);
    colorMap = dsatur(target);
end

function [target,graph,colorMap] = get_dbm_graph(nh, nd, graph)
    nv = graph.nv;
    graph.visIndices  = 1:nv;
    graph.hidIndices  = nv+1 : nv+nh;
    graph.deepIndices = nv+nh+1 : nv+nh+nd;

    target = [zeros(nv, nv), ones(nv, nh), zeros(nv, nd);
              ones(nh, nv), zeros(nh, nh), ones(nh, nd);
              zeros(nd, nv), ones(nd, nh), zeros(nd, nd)];

    graph.nh = nh;
    graph.nd = nd;
    graph.num_pbits = size(target, 1);

    % Define layers
    graph.layers = {graph.visIndices, graph.hidIndices, graph.deepIndices};
    graph.num_layers = numel(graph.layers);
    colorMap = dsatur(target);
end

function [target,graph, colorMap] = get_sparse_rbm_graph(h, v, k, graph)
    % Sparse RBM: each visible unit connects to k consecutive hidden units
    % (with wrap-around), giving a banded visible-hidden adjacency.
    graph.visIndices = 1:v;
    graph.hidIndices = v+1 : v+h;

    B = zeros(v,h);
    for ii = 1:v
        columns = mod((ii-(k-1)/2:ii+(k-1)/2)-1, h) + 1;
        B(ii,columns) = ones(1,length(columns));
    end

    A = zeros(v+h,v+h);
    A(1:v,v+1:v+h) = B;
    target = A + (A.');

    % Store RBM-specific properties in the graph structure
    graph.nh = h;
    graph.num_pbits = size(target, 1); % Total number of units (visible + hidden)
    graph.layers = {graph.visIndices, graph.hidIndices};
    graph.num_layers = numel(graph.layers);
    colorMap = dsatur(target);
end

function [target, JJ, graph, colorMap] = build_dbm_from_files(W_file, Wp_file, graph)
    % BUILD_DBM_FROM_FILES  Load W & Wp, build adjacency + weighted DBM.
    %
    %   [target, JJ, graph, colorMap] = ...
    %        build_dbm_from_files('W.txt','Wp.txt')
    %
    %   File formats (zero-based):
    %     - W.txt  : first line "nv nh"
    %                then lines "i j weight" for visible->hidden edges
    %     - Wp.txt : first line "nh nd"
    %                then lines "i j weight" for hidden->deep  edges
    %
    %   Outputs:
    %     - target   = binary adjacency (num_pbits x num_pbits)
    %     - JJ       = sparse weight matrix  (same size; zeros where no edge)
    %     - graph    = struct with nv,nh,nd,vis/hid/deepIndices,layers,...
    %     - colorMap = dsatur coloring on target

    %--- Read the W (visible-hidden) file -------------------------------
    W_data = dlmread(W_file, '', 1, 0);
    i_W = W_data(:,1) + 1;
    j_W = W_data(:,2) + 1;
    s_W = W_data(:,3);

    nv   = max(i_W);
    nh_1 = max(j_W);

    %--- Read the Wp (hidden-deep) file -------------------------------
    Wp_data = dlmread(Wp_file, '', 1, 0);

    i_Wp = Wp_data(:,1) + 1;
    j_Wp = Wp_data(:,2) + 1;
    s_Wp = Wp_data(:,3);

    nh_2 = max(i_Wp);

    nh = max(nh_1,nh_2);
    nd = max(j_Wp);

    %--- Build graph struct ---------------------------------------------
    graph.nv = nv;
    graph.nh = nh;
    graph.nd = nd;
    graph.num_pbits = nv + nh + nd;

    graph.visIndices  = 1 : nv;
    graph.hidIndices  = nv+1 : nv+nh;
    graph.deepIndices = nv+nh+1 : nv+nh+nd;

    graph.layers = {graph.visIndices, graph.hidIndices, graph.deepIndices};
    graph.num_layers = numel(graph.layers);

    %--- Build sparse weight matrix JJ ----------------------------------
    JJ_W  = sparse(i_W, j_W, s_W, nv, nh);
    JJ_Wp = sparse(i_Wp, j_Wp, s_Wp, nh, nd);

    N = nv + nh + nd;       % total number of p-bits
    JJ = sparse(N, N);

    visIdx  = graph.visIndices;
    hidIdx  = graph.hidIndices;
    deepIdx = graph.deepIndices;
    JJ(visIdx, hidIdx)  = JJ_W;   % visible -> hidden block
    JJ(hidIdx, deepIdx) = JJ_Wp;  % hidden  -> deep   block

    JJ = JJ + JJ.';   % symmetrize (undirected couplings)
    JJ = full(JJ);

    %--- Binary adjacency from JJ ---------------------------------------
    target = double(JJ ~= 0);
    colorMap = dsatur(target);
end
