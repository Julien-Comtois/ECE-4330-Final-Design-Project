clc, clearvars, close all;

%% Design Parameters
Vout = 18; % Output voltage (V)
Vin = 29.4; % Maximum battery voltage (V) 
Io = 2.0; % Maximum output current (A)
D = Vout / Vin; % Duty cycle
fs = 150e3; % Switching frequency (Hz)

%% Component Values (from datasheets & Coilcraft tool website) 
% MOSFET: CSD18543Q3A (TI)
Rds_25 = 8.1e-3; % Rds(on) typ, VGS = 10 V, ID = 12 A, 25 C (Ohms)
Tj_est = 100; % Estimated junction temperature (C). Update after thermal check *Not used directly in calculation*
k_Rds  = 1.45; % Normalized Rds(on) at Tj_est (datasheet Fig. 8)
Rds_on = Rds_25 * k_Rds; % On-state resistance at Tj_est (Ohms)
tr = 18e-9; % Rise time (s) (VDS = 30 V, VGS = 10 V, ID = 12 A, RG = 0)
tf = 4e-9; % Fall time (s)

% Diode: PMEG6030CEP (Nexperia)
VF = 0.39; % Forward voltage at IF = 3 A, 25 C (V)

% Inductor: MSS1583-154 (Coilcraft)
L = 150e-6; % Inductance, +/-10% (H) 
Pind = 0.695; % Total inductor loss (DCR + core) from Coilcraft tool at 150 kHz, 50 C ambient (W)

% Capacitor: EEH-ZK1V331P (Panasonic)
C = 330e-6; % Nominal capacitance (F)
ESR_C = 0.020; % ESR at 100 kHz, 20 C (Ohms)

%% Inductor Ripple, Currents & Output Voltage Ripple
delta_IL = Vout * (1 - D) / (L * fs); % Peak-to-peak inductor ripple (A)
Irms_Q = sqrt(D * (Io^2 + delta_IL^2/12)); % MOSFET RMS current (A)
Iavg_D = (1 - D) * Io; % Diode average current (A)
Irms_C = delta_IL / sqrt(12); % Capacitor RMS ripple current (A)

dVout_pp = Vout * (1 - D) / (8 * L * C * fs^2); % Approximate total peak-to-peak output voltage ripple

%% Losses
Pmos_cond = Irms_Q^2 * Rds_on; % MOSFET conduction loss (W)
Pmos_sw = 0.5 * Vin * Io * (tr + tf) * fs; % MOSFET switching loss (W)
Pmos_total = Pmos_cond + Pmos_sw; % Total MOSFET loss (W)
Pdiode_cond = VF * Iavg_D; % Diode conduction loss (W)
Pcap_esr = Irms_C^2 * ESR_C; % Capacitor ESR loss (W)

Ploss = Pmos_total + Pdiode_cond + Pind + Pcap_esr; % Total converter loss (W)

%% Efficiency (for comparison with PLECS) 
Pout = Vout * Io;
eta  = 100 * Pout / (Pout + Ploss);

%% Print Results
fprintf('=== Buck Converter Summary (Vin = %.1f V, fs = %.0f kHz) ===\n', Vin, fs/1e3);
fprintf('Inductor Ripple (dIL):     %.3f A\n', delta_IL);
fprintf('Output Voltage Ripple (dVc):  %.2f mV\n\n', dVout_pp * 1e3);

fprintf('MOSFET Conduction Loss:    %.4f W\n', Pmos_cond);
fprintf('MOSFET Switching Loss:     %.4f W\n', Pmos_sw);
fprintf('MOSFET Total Loss:         %.4f W\n', Pmos_total);
fprintf('Diode Conduction Loss:     %.4f W\n', Pdiode_cond);
fprintf('Inductor Total Loss:       %.4f W\n', Pind);
fprintf('Capacitor ESR Loss:        %.4f W\n', Pcap_esr);
fprintf('------------------------------------------\n');
fprintf('Total Converter Loss:      %.4f W\n', Ploss);
fprintf('Output Power (Pout):       %.2f W\n', Pout);
fprintf('Efficiency (eta):          %.2f %%\n', eta);