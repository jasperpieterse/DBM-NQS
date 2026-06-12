%% NQS.m - run a CPU variational Monte Carlo (VMC) training of a Boltzmann-machine
%% neural quantum state on the graph produced by GRAPH.m.
%
% Run GRAPH.m first to create graph.mat, then run this script.
%
clc;
clearvars;
close all;

% Add this script's folder and all subfolders to the MATLAB path.
addpath(genpath(fileparts(which('NQS.m'))));

% Load the graph created by GRAPH.m.
load graph.mat W graph colorMap
disp('Graph properties:');
disp(graph);

%% ==================== Simulation settings (edit these) ====================
params = struct();

% Method selection. The eloc estimator must match the architecture in graph.mat:
% RBM -> eloc = 1 (exact); DBM -> eloc = 2 (dual sampling). See README.
params.sampler   = 0;  % sampler:       0 = CPU Gibbs; FPGA samplers not implemented in this version
params.Ok        = 1;  % log-derivs:    0 = sampled, 1 = exact
params.eloc      = 1;  % local energy:  0 = naive, 1 = exact, 2 = dual sampling, 3 = DSA
params.optimizer = 1;  % optimizer:     0 = SGD, 1 = dense SR, 2 = Min-SR

% Optimization
params.maxIter    = 1000;  % number of optimization iterations
params.NT         = 1000;  % outer samples per iteration (N_O)
params.NT_clamped = 100;  % inner clamped samples for ratio estimation (N_I)
params.eta        = 0.1 * ones(1, params.maxIter);  % learning-rate schedule

% Random seed (for reproducibility)
params.rng = 123;
rng(params.rng);

% Stochastic-reconfiguration regularization: lambda_p = max(lambda_0 * b0^iter, lambda_min)
params.lambda_0   = 100;
params.b0         = 0.97;
params.lambda_min = 1e-4;

% Model initialization
params.bias_init     = 0.001;  % initial biases
params.coupling_init = 0.001;  % initial couplings
params.beta          = 1;      % inverse temperature

% Quantum model: 1D transverse-field Ising model (nearest-neighbour, PBC)
params.Gamma = 1;  % transverse field
params.h     = 0;  % longitudinal field (0 in this version)
params.J     = 1;  % coupling strength

params.actual_energy = graph.nv * compute_GSE_TFIM(graph.nv, params.J, params.Gamma);
fprintf('Exact ground-state energy: %.12f\n', params.actual_energy);

%% ==================== Bookkeeping (no need to edit) ====================
% Human-readable labels for the chosen method (used by the plotting routines).
sampler_names   = {'CPU'};
optimizer_names = {'SGD', 'SR', 'MinSR'};
Ok_names        = {'Sampled', 'Exact'};
eloc_names      = {'Sampled', 'Exact', 'Dual Sampling', 'DSA'};
params.sampler_str   = sampler_names{params.sampler + 1};
params.optimizer_str = optimizer_names{params.optimizer + 1};
params.Ok_str        = Ok_names{params.Ok + 1};
params.Eloc_str      = eloc_names{params.eloc + 1};
fprintf('Method: %s sampler | %s optimizer | local energy = %s | O_k = %s\n', ...
        params.sampler_str, params.optimizer_str, params.Eloc_str, params.Ok_str);

% Output folder: Results/<graph>/<N>_Qubits/<sampler>/<optimizer>/RNG_<seed>/<timestamp>
params.run_timestamp = datetime('now', 'Format', 'MM_dd_HH_mm');
params.path_to_run = fullfile(graph.path_to_graph, params.sampler_str, ...
    params.optimizer_str, sprintf('RNG_%d', params.rng), char(params.run_timestamp));
if ~exist(params.path_to_run, 'dir')
    mkdir(params.path_to_run);
end

% Save the settings and a copy of the graph for reproducibility.
params.results_file = fullfile(params.path_to_run, 'results.mat');
save(fullfile(params.path_to_run, 'parameters.mat'), 'params');
save(fullfile(params.path_to_run, 'graph.mat'), 'W', 'graph', 'colorMap');

results = struct();
results.actual_energy = params.actual_energy;
fprintf('Run output will be saved to %s\n', params.path_to_run);

%% ==================== Run ====================
results = run_NQS(W, colorMap, graph, params, results);
save(fullfile(pwd, 'results.mat'), 'results');  % convenience copy in the repo root

% Plots (saved as PNG so they are viewable without MATLAB).
energy_plot = plot_single_run(results, graph, params);
exportgraphics(energy_plot, fullfile(params.path_to_run, 'energy_vs_iterations.png'));
rel_plot = plot_relative_error(results, graph, params);
exportgraphics(rel_plot, fullfile(params.path_to_run, 'relative_error.png'));

fprintf('Plots saved to %s\n', params.path_to_run);
