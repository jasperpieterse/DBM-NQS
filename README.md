# Deep Boltzmann Machine Neural Quantum States (DBM-NQS)

Code accompanying my MSc thesis on **Neural Quantum States based on Deep Boltzmann machines**.

This repository contains a **CPU implementation** of variational Monte Carlo (VMC) training for **Restricted Boltzmann Machines (RBMs)** and **Deep Boltzmann Machines (DBMs)** used as neural quantum states.

## Overview
This code implements Boltzmann-machine neural quantum states for the **one-dimensional transverse-field Ising model** within a variational Monte Carlo framework.

Both **RBM** and **DBM** architectures are supported.

For RBMs, the quantities needed for VMC—such as logarithmic derivatives and wavefunction ratios—can be computed **analytically**.  
For DBMs, these quantities are no longer available in closed form and must instead be **estimated through sampling**.

To make DBM training stable, this implementation uses a **dual-sampling procedure** to estimate the off-diagonal wavefunction ratios that appear in the local energy.

The accompanying MSc thesis explains the methods and this code in further detail; this repository is the reference implementation and the data behind the figures.

## Dual Sampling
<p align="center">
  <img src="assets/dbm_dual_sampling_sequential_spins.gif" alt="Dual sampling animation" width="800">
</p>

The animation above illustrates the dual-sampling procedure used when training DBM neural quantum states.

First, an **outer Gibbs sampling step** generates a joint sample of the full DBM state.  
Next, an **inner sampling loop** runs for each visible spin. During this step, all visible spins are **clamped** except one, which remains free. A short Gibbs chain is then used to estimate the probability that this spin flips under the clamped configuration.

These conditional probabilities are used to estimate the **wavefunction ratios** needed to evaluate the off-diagonal terms of the Hamiltonian. This process is repeated for each visible spin when computing the local energy during VMC optimization.

## Scope

This repository contains the code to reproduce the **CPU results** presented in the thesis. The **FPGA-based sampler** described in the thesis is omitted. The CPU and FPGA paths share the same VMC loop;
only the sampler back-end differs.

This split is also why the workflow is two separate scripts (`GRAPH.m` then
`NQS.m`) rather than one: the graph topology had to be built and exported first
so it could be loaded onto the FPGA before sampling. The CPU path keeps the same
two-step structure for consistency — run `GRAPH.m` once to produce `graph.mat`,
then run `NQS.m` to train on it.

`GRAPH.m` can also build **D-Wave hardware graphs** (Chimera, Pegasus, Zephyr),
which were used to explore sparse Boltzmann-machine topologies. The generators
for those topologies depend on D-Wave's proprietary code and are **omitted here
for licensing reasons**; only the RBM and DBM builders are included. The
corresponding `graph_type` cases can be re-added to the `graph_types` dispatch
in `GRAPH.m` by supplying your own D-Wave adjacency/coloring routines (e.g. via
`dwave_networkx`).




## Repository structure

```
.
├── GRAPH.m              # Step 1: build the Boltzmann-machine graph -> graph.mat
├── NQS.m                # Step 2: run VMC training on the saved graph
├── Functions/
│   ├── run_NQS.m        # Main VMC optimization loop
│   ├── Samplers/
│   │   ├── CPU_sampler.m          # Joint Gibbs sampler over the full BM state
│   │   └── CPU_sampler_clamped.m  # Clamped inner Gibbs loop for dual sampling
│   ├── GraphCreation/   # RBM/DBM graph builders
│   ├── Helpers/         # TFIM ground-state energy, spin<->decimal conversions, adjacency utilities
│   └── Plotting/        # Single-run energy and relative-error plots
├── figures/             # Scripts + data to reproduce the thesis figures
│   ├── CH4_scaling_analysis.ipynb   # Chapter 4 scaling model
│   └── Fig6_1 … Fig6_7/             # Chapter 6 figures: run data + plot script + output PDF
├── assets/              # Dual-sampling animation + notebooks that generate it
└── thesis.pdf           # The accompanying MSc thesis
```

Running `NQS.m` creates a `Results/` folder for the run outputs; it is not
shipped with the repository.

## Requirements

- MATLAB (developed on R2023+). No Python or external dependencies are required
  for the RBM/DBM workflow.

## Usage

The workflow is two steps: build a graph, then train on it. Both scripts are run
from the repository root (they add their own subfolders to the path).

1. **Generate a graph.** Set the parameters at the top of `GRAPH.m` — `graph.name`,
   `graph.nv` (number of visible spins), and the architecture (`'RBM'` or `'DBM'`,
   chosen via `graph_type`) — and run it. This saves `graph.mat` (containing the
   adjacency `W`, the `graph` struct, and `colorMap`).

   ```matlab
   GRAPH
   ```

2. **Run the VMC training.** Set the simulation parameters at the top of `NQS.m`
   and run it. **The estimator must match the architecture you built** — this is
   the one pairing to get right:

   | Architecture | `params.eloc`        | `params.Ok` | Notes                          |
   |--------------|----------------------|-------------|--------------------------------|
   | RBM          | `1` (Exact)          | `1`         | local quantities are analytic  |
   | DBM          | `2` (Dual Sampling)  | `1`         | ratios estimated by sampling   |

   Other key parameters:

   - `params.optimizer` — `0` SGD, `1` dense SR, `2` Min-SR.
   - `params.maxIter`, `params.NT`, `params.NT_clamped` — iterations, samples
     per iteration (\(N_O\)), clamped inner-loop samples (\(N_I\)).
   - `params.Gamma`, `params.J` — TFIM transverse field and coupling.

   ```matlab
   NQS
   ```

   Output (`parameters.mat`, `graph.mat`, `results.mat`) is written under
   `Results/<graph_name>/<N>_Qubits/.../RNG_<seed>/<timestamp>/`, and energy /
   relative-error plots are produced at the end of the run.


## Figures and open data
The `figures/` folder holds the scripts and data behind the figures in the
thesis, so the results are fully open and reproducible:

- `CH4_scaling_analysis.ipynb` — the Chapter 4 computational-scaling model.
- `Fig6_1/` … `Fig6_7/` — one folder per Chapter 6 figure, each containing the
  run data (`.mat`), the plot script (`.m`), and the output figure (`.pdf`).

### Scaling analysis
The computational-scaling comparison in Chapter 4 is a **standalone, pure-Python
model** (no simulation data required): `figures/CH4_scaling_analysis.ipynb`. It
estimates the per-iteration cost of sampling, local-energy evaluation, and the
Min-SR parameter update for several training setups, and produces the four-panel
scaling figure.


### NetKet reference (Figure 6.1)
The RBM baseline in Chapter 6 is validated against an independent reference built
with [NetKet](https://www.netket.org/). The code is
`figures/Fig6_1/NetKet.ipynb`.


## Notation

The code uses variable names that predate the thesis notation.
They are kept as-is so the shipped example data (`*.mat`) loads without changes;
this table maps each code symbol to the thesis symbol it represents.

| Code            | Thesis             | Meaning                                                    |
|-----------------|--------------------|------------------------------------------------------------|
| `JJ` / `J`      | \(W, W'\)          | Boltzmann-machine **weight** matrix (the learned couplings) |
| `hh` / `h`      | \(a, b, c\)        | concatenated **bias** vector (visible / hidden / deep)      |
| `W`             | adjacency          | **binary adjacency** mask (connectivity, *not* the weights) |
| `mm`, `m_init`  | \(\sigma, h, d\)   | sampled spin configurations of the full network            |
| `graph.nv/nh/nd`| \(N_v, N_h, N_d\)  | visible / hidden / deep unit counts                        |
| `params.NT`     | \(N_O\)            | outer samples per iteration                                |
| `params.NT_clamped` | \(N_I\)        | inner (clamped) samples in the dual-sampling loop          |
| `colorMap`      | —                  | chromatic coloring for parallel Gibbs updates (dsatur)     |
| `Ok`            | \(O_k\)            | log-derivatives of the wavefunction w.r.t. parameters      |
| `pall`          | \(\|\psi\|^2\)     | empirical visible-marginal distribution                    |
| `elocs`         | \(E^{\mathrm{loc}}(\sigma)\) | local energies                                    |

> Note: `W` in the code is the **adjacency mask**, whereas \(W\) in the thesis is
> the **weight** matrix (called `JJ`/`J` here). This is the one naming clash to
> keep in mind when reading the code against the thesis.

## Citation

If you use this code, please cite the accompanying MSc thesis.

## Acknowledgements

This research was conducted in close collaboration with **Shuvro Chowdhury** at
the OPUS Lab (UC Santa Barbara). Chowdhury provided an initial implementation of
the Variational Monte Carlo loop for training the neural quantum state, which was
extended to produce the results in the thesis and this repository. The FPGA-based
probabilistic sampler (not included here) builds on hardware developed by Navid
Aadit and collaborators at the OPUS Lab.
