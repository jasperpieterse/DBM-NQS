function actual_energy = compute_GSE_TFIM(num_qubits, J, Gamma)
    % This function computes the ground state energy per spin for a 1D TFIM
    % with periodic boundary conditions, given the number of qubits (N), J, and Gamma.
    % It returns the actual ground state energy of the system.

    % Calculate the ratio of J to Gamma
    if Gamma == 0
        % For \Gamma = 0, the Hamiltonian reduces to the classical Ising model
        actual_energy = -J;
        return;
    end

    lb = J / (Gamma);

    N = num_qubits;
    m = -(N-1)/2:1:(N-1)/2;
    q = 2*pi*m/N;
    wq = sqrt(1+2*lb*cos(q)+lb^2);
    actual_energy = -sum(wq)/N*Gamma;

end
