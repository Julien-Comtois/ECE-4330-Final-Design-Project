clc, clearvars, close all;

% Design Parameters

Vout = 18; % Output voltage (V)
Vin = 29.4; % Maximum battery voltage (V)
Io = 2.0; % Maximum output current (A)

ripple_percent = 0.20; % 20% of full-load current
delta_IL = ripple_percent * Io; % Inductor ripple (A)

D = Vout / Vin; % Ideal buck converter duty cycle in CCM

% Switching frequency range
fs = linspace(10e3, 500e3, 500); % 10 kHz to 500 kHz

Pout = Vout * Io; % Output power (W)


%% Plot 1: Switching frequency vs Inductance

L = (Vout * (1-D)) ./ (delta_IL .* fs);

figure(1);

plot(fs/1000, L*1e6, 'LineWidth', 2);

grid on;
xlabel('Switching Frequency (kHz)');
ylabel('Required Inductance (\muH)');
title('Switching Frequency vs. Required Inductance');
xlim([10 500]);

%% MOSFET and diode loss parameters
% General placeholder values for now just to get an idea

% MOSFET parameters
Rds_on = 50e-3; % MOSFET on-resistance (Ohms)

tri = 20e-9; % MOSFET current rise time (s)
ta = 30e-9; % Reverse recovery time component (s)
tf = 20e-9; % MOSFET voltage fall time (s)
trv = 20e-9; % MOSFET voltage rise time (s)
tfi = 20e-9; % MOSFET current fall time (s)

% Diode parameters
VFM = 0.7; % Diode forward voltage (V)
IRRM = 0.5; % Diode reverse recovery current (A)
tb = 30e-9; % Diode recovery time component (s)


%% MOSFET switching losses with reverse recovery

% Turn-on switching loss:
Psw_on = 0.5 * Vin * (Io + IRRM) * (tri + ta) .* fs ...
       + 0.5 * Vin * Io * tf .* fs;

% Turn-off switching loss:
Psw_off = 0.5 * Vin * Io * (trv + tfi) .* fs;

% Total MOSFET switching loss:
Pmos_sw = Psw_on + Psw_off;

% MOSFET conduction loss:
Pmos_cond = D * (Io^2) * Rds_on;

% Total MOSFET loss
Pmos_total = Pmos_sw + Pmos_cond;


% DIODE losses with reverse recovery

% Diode conduction loss:
Pdiode_cond = (1-D) * VFM * Io;

% Diode reverse recovery loss:
Pdiode_rr = 0.5 * IRRM * tb * Vin .* fs;

% Total diode loss
Pdiode_total = Pdiode_cond + Pdiode_rr;


% Total converter losses = MOSFET losses + Diode losses
Ploss = Pmos_total + Pdiode_total;


%% PLOT 2: TOTAL LOSSES VS. SWITCHING FREQUENCY

figure(2);

plot(fs/1000, Ploss, 'LineWidth', 2);

grid on;
xlabel('Switching Frequency (kHz)');
ylabel('Total Power Loss (W)');
title('Total Converter Losses vs. Switching Frequency');

xlim([10 500]);


%% PLOT 3: EFFICIENCY VS. SWITCHING FREQUENCY

% Efficiency = Pout / (Pout + Ploss)

Efficiency = Pout ./ (Pout + Ploss);

figure(3);

plot(fs/1000, Efficiency*100, 'LineWidth', 2);

grid on;
xlabel('Switching Frequency (kHz)');
ylabel('Efficiency (%)');
title('Converter Efficiency vs. Switching Frequency');

xlim([10 500]);


