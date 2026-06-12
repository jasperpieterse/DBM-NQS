%% ============================================================
%  MasterPlot.m  -  relative error vs N_O  (with error bars)
%  Loads ALL runs (R1, R2, ...) per config from dedicated subfolders,
%  uses only the first 1000 iterations of each run, and plots the
%  mean +/- std across runs.
%% ============================================================

%% ---- User settings -----------------------------------------
configs      = {'10_10', '10_20', '10_40', '10_80'};  % subfolder = config name
alpha_values = [1, 2, 4, 8];                           % alpha for each config (same order)
NT_tags      = {'NT100', 'NT1000', 'NT10000', 'NT100000'};
NT_values    = [1e2, 1e3, 1e4, 1e5];

max_iter = 1000;   % only use the first 1000 iterations of each run
last_n   = 50;     % average rel. error over the last last_n of those 1000 iters

n_cfg = numel(configs);
n_nt  = numel(NT_tags);

%% ---- Load all runs and compute per-run relative errors -----
mean_rel_err = nan(n_cfg, n_nt);   % rows = config/alpha, cols = N_O
std_rel_err  = nan(n_cfg, n_nt);
n_runs_used  = zeros(n_cfg, n_nt);

actual_energy = [];  % taken from the first successfully loaded run

missing_groups = {};   % (config, NT) groups with no files
short_runs     = {};   % runs with fewer than max_iter iterations
dup_warnings   = {};   % duplicate-data warnings
seen_files     = {};   % all resolved file paths, for global duplicate-file check

for c = 1:n_cfg
    cfg = configs{c};
    for t = 1:n_nt
        % Files like  10_10/10_10_NT100_R1.mat , _R2.mat , ...
        % (adjust the folder part below if your subfolders are named differently)
        pattern = fullfile(cfg, sprintf('%s_%s_R*.mat', cfg, NT_tags{t}));
        files   = dir(pattern);

        if isempty(files)
            warning('No run files found for pattern: %s', pattern);
            missing_groups{end+1} = sprintf('%s / %s', cfg, NT_tags{t}); %#ok<SAGROW>
            continue;
        end

        run_errors = nan(numel(files), 1);
        E_store    = cell(numel(files), 1);  % truncated Emean per run, for dup check
        for r = 1:numel(files)
            fpath = fullfile(files(r).folder, files(r).name);

            % --- global duplicate-file safeguard ---
            if any(strcmp(fpath, seen_files))
                dup_warnings{end+1} = sprintf('Duplicate file path loaded twice: %s', fpath); %#ok<SAGROW>
            end
            seen_files{end+1} = fpath; %#ok<SAGROW>

            S   = load(fpath);   % loads 'results'
            res = S.results;

            if isempty(actual_energy)
                actual_energy = res.actual_energy;
            end

            E     = res.Emean(:);                       % full Emean series
            if numel(E) < max_iter
                short_runs{end+1} = sprintf('%s  (only %d iters, expected >= %d)', ...
                                            fpath, numel(E), max_iter); %#ok<SAGROW>
            end
            n_use = min(max_iter, numel(E));            % cap at first 1000
            E     = E(1:n_use);                         % first 1000 iterations
            win   = E(max(1, n_use - last_n + 1):n_use);% last last_n of those

            E_store{r}    = E;
            run_errors(r) = mean(abs(win - actual_energy) ./ abs(actual_energy));
        end

        % --- duplicate-data safeguard (identical Emean within a group) ---
        for a = 1:numel(files)
            for b = a+1:numel(files)
                if numel(E_store{a}) == numel(E_store{b}) && isequal(E_store{a}, E_store{b})
                    dup_warnings{end+1} = sprintf('Identical Emean in %s/%s: %s == %s', ...
                        cfg, NT_tags{t}, files(a).name, files(b).name); %#ok<SAGROW>
                end
            end
        end

        mean_rel_err(c, t) = mean(run_errors, 'omitnan');
        std_rel_err(c, t)  = std(run_errors, 0, 'omitnan');  % sample std across runs
        n_runs_used(c, t)  = sum(~isnan(run_errors));
    end
end

%% ---- Safeguard report ---------------------------------------
fprintf('\n===== Load / integrity report =====\n');

% Completeness: every (config, NT) group should have at least one run
n_expected = n_cfg * n_nt;
n_loaded   = nnz(n_runs_used > 0);
fprintf('Groups loaded: %d / %d expected.\n', n_loaded, n_expected);
if ~isempty(missing_groups)
    fprintf('  MISSING groups (no files found):\n');
    fprintf('    - %s\n', missing_groups{:});
end

% Consistency: warn if run counts differ across groups
counts = n_runs_used(n_runs_used > 0);
if ~isempty(counts) && numel(unique(counts)) > 1
    fprintf('  WARNING: run counts are not uniform across groups (min %d, max %d).\n', ...
            min(counts), max(counts));
    for c = 1:n_cfg
        for t = 1:n_nt
            if n_runs_used(c,t) > 0
                fprintf('    %s / %s : %d run(s)\n', configs{c}, NT_tags{t}, n_runs_used(c,t));
            end
        end
    end
elseif ~isempty(counts)
    fprintf('  All loaded groups have %d run(s) each.\n', counts(1));
end

% Short runs
if ~isempty(short_runs)
    fprintf('  WARNING: runs with fewer than %d iterations:\n', max_iter);
    fprintf('    - %s\n', short_runs{:});
end

% Duplicates
if isempty(dup_warnings)
    fprintf('  No duplicate files or duplicate Emean data detected.\n');
else
    fprintf('  WARNING: possible duplicate data:\n');
    fprintf('    - %s\n', dup_warnings{:});
end
fprintf('===================================\n\n');

% For consistency with the rest of the script
rel_errors_by_alpha = mean_rel_err;

%% ---- Print mean +/- std for each point ----------------------
fprintf('\nRelative error (mean +/- std across runs)\n');
fprintf('%-8s %-6s %12s %12s %14s %6s\n', ...
        'config', 'alpha', 'N_O', 'mean', 'std', 'nruns');
fprintf('%s\n', repmat('-', 1, 60));
for c = 1:n_cfg
    for t = 1:n_nt
        fprintf('%-8s %-6d %12g %12.4e %14.4e %6d\n', ...
            configs{c}, alpha_values(c), NT_values(t), ...
            mean_rel_err(c,t), std_rel_err(c,t), n_runs_used(c,t));
    end
end
fprintf('\n');

%% ---- NetKet reference values --------------------------------
% Per-alpha final relative error of the NetKet RBM reference (dashed lines).
% These values are reproduced by NetKet.ipynb and recorded in
% netket_reference.csv (alpha, relative_error) in this folder.
NETKET_error_1 = 3.4763101420e-05; % alpha = 1
NETKET_error_2 = 1.2940493547e-05; % alpha = 2
NETKET_error_4 = 5.2752047598e-06; % alpha = 4
NETKET_error_8 = 4.4038940607e-06; % alpha = 8
NETKET_errors  = [NETKET_error_1, NETKET_error_2, NETKET_error_4, NETKET_error_8];

%% ---- Common style settings ----------------------------------
customColors = [
    0.50, 0.00, 0.00;  % dark red
    0.75, 0.05, 0.05;  % deep red
    0.90, 0.30, 0.10;  % red-orange
    0.98, 0.60, 0.15;  % orange
];
refColors = 0.55 * customColors + 0.45 * ones(size(customColors));  % lighter refs
fig_pos   = [1 1 8 6];

%% ============================================================
%  Figure 2: relative error vs N_O (with error bars)
%% ============================================================
fig2 = figure('Color', 'w');
ax2  = axes(fig2);
hold(ax2, 'on');

% Main DBM curves with error bars (mean +/- std across runs)
for i = 1:length(alpha_values)
    hCurve(i) = errorbar(ax2, NT_values, mean_rel_err(i,:), std_rel_err(i,:), '-o', ...
        'LineWidth', 2.4, ...
        'Color', customColors(i,:), ...
        'MarkerSize', 8, ...
        'MarkerFaceColor', 'w', ...
        'CapSize', 6, ...
        'DisplayName', ['\alpha = ', num2str(alpha_values(i))]);
end

% NetKet reference lines (same alpha colors, lighter + dashed)
for i = 1:length(alpha_values)
    yline(ax2, NETKET_errors(i), '--', ...
        'Color', refColors(i,:), ...
        'LineWidth', 1.8, ...
        'HandleVisibility', 'off');
end

% Dummy dashed line for legend explanation
refColor = [0.65 0.55 0.55];
hNetKet  = plot(nan, nan, '--', 'Color', refColor, 'LineWidth', 3.0);

xlabel('Sample Size N_O', 'FontSize', 26, 'FontName', 'Helvetica');
ylabel('Relative Error \epsilon_{rel}', 'FontSize', 26, 'FontName', 'Helvetica');

set(ax2, ...
    'YScale', 'log', ...
    'XScale', 'log', ...
    'FontName', 'Helvetica', ...
    'FontSize', 22, ...
    'LineWidth', 1.2, ...
    'TickDir', 'out', ...
    'Layer', 'top', ...
    'Box', 'on', ...
    'XColor', 'k', ...
    'YColor', 'k', ...
    'XMinorTick', 'on', ...
    'YMinorTick', 'on');

xticks(ax2, NT_values);
xlim(ax2, [1e2, 1e5]);
ylim(ax2, [1e-6, 1e-3]);

% First legend: DBM curves
legend([hCurve hNetKet], ...
       {'\alpha = 1', '\alpha = 2', '\alpha = 4', '\alpha = 8', 'NetKet'}, ...
       'Location', 'northeast', ...
       'FontSize', 18, 'FontName', 'Helvetica');

% Second (hidden) axes for NetKet reference legend entries
ax2_legend = axes('Position', ax2.Position, ...
    'Color', 'none', ...
    'XColor', 'none', ...
    'YColor', 'none', ...
    'HitTest', 'off', ...
    'HandleVisibility', 'off');
hold(ax2_legend, 'on');

for i = 1:length(alpha_values)
    hRefLegend(i) = plot(ax2_legend, nan, nan, '--', ...
        'Color', refColors(i,:), ...
        'LineWidth', 1.8);
end
ax2_legend.Visible = 'off';

set(fig2, 'Units', 'Inches', 'Position', fig_pos);
set(fig2, 'PaperUnits', 'Inches', 'PaperPosition', fig_pos, 'PaperSize', fig_pos(3:4));

exportgraphics(fig2, 'FigNetKetBench_NT.pdf', ...
    'ContentType', 'vector', 'BackgroundColor', 'none');


cfg = '10_40'; tag = 'NT10000';
files = dir(fullfile(cfg, sprintf('%s_%s_R*.mat', cfg, tag)));
Efirst = nan(numel(files),1); Elast = nan(numel(files),1);
for r = 1:numel(files)
    E = load(fullfile(files(r).folder, files(r).name)).results.Emean(:);
    Efirst(r) = E(2);        % early iteration
    Elast(r)  = E(1000);     % converged tail
end
disp('Early iter (should differ across seeds):'),  fprintf('%.12f\n', Efirst)
disp('Iter 1000 (identical => true convergence):'), fprintf('%.12f\n', Elast)