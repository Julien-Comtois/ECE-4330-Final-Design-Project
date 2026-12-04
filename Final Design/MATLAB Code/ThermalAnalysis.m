clear; clc;

%% operating points and component values
% full load first, then light load
Vbat = [21; 24; 29.4; 21; 24; 29.4];
Rload = [9; 9; 9; 72; 72; 72];
Vref = 18.4;
fs = 150e3;
Rbat = 0.05;
L = 150e-6;
RL = 0.151;
RC = 0.006;
Rds = 0.0103;
VF0 = 0.28;
RD = 0.075;
tr = 18e-9;
tf = 4e-9;
Ta = 50;
RthQ = 160;
RthD = 120;
RthL = 59.27;
% core and AC winding loss inputs from Coilcraft results used in PLECS
Pcore = [0.007836; 0.022497; 0.052791; 0.006399; 0.021059; 0.051353];

%% Calculated voltage, current and losses
for k = 1:6
    Vo(k,1) = 18;
    D(k,1) = Vref/Vbat(k);
    % iterate the nonideal volt-second balance
    for n = 1:100
        Io(k,1) = Vo(k)/Rload(k);
        Vin(k,1) = Vbat(k)-Rbat*D(k)*Io(k);
        D(k,1) = min(Vref/Vin(k),1);
        VF = VF0+RD*Io(k);
        Vnew = D(k)*Vin(k)-D(k)*Io(k)*Rds-(1-D(k))*VF-Io(k)*RL;
        if abs(Vnew-Vo(k)) < 1e-6
            Vo(k) = Vnew;
            break
        end
        Vo(k) = Vnew;
    end
    Io(k) = Vo(k)/Rload(k);
    dIL(k,1) = (Vo(k)+Io(k)*RL+VF)*(1-D(k))/(L*fs);
    ILmin(k,1) = Io(k)-dIL(k)/2;
    ILmax(k,1) = Io(k)+dIL(k)/2;
    ILrms(k,1) = sqrt(Io(k)^2+dIL(k)^2/12);
    IQrms = sqrt(D(k))*ILrms(k);
    IDavg(k,1) = (1-D(k))*Io(k);
    ICrms(k,1) = dIL(k)/sqrt(12);

    % switching loss using peak and valley current
    Psw(k,1) = 0.5*(Vbat(k)+VF)*fs*(ILmin(k)*tr+ILmax(k)*tf);

    % MOSFET temperature iteration
    TQ = 100;
    for n = 1:100
        Rds_hot = 0.0081*(1+0.006*(TQ-25));
        PQ(k,1) = IQrms^2*Rds_hot;
        Tnew = Ta+RthQ*(PQ(k)+Psw(k));
        Qchange(k,1) = abs(Tnew-TQ);
        TQ = Tnew;
        if Qchange(k) < 0.01
            break
        end
    end
    TjQ(k,1) = TQ;
    Qiter(k,1) = n;

    % diode temperature iteration
    TD = 100;
    for n = 1:100
        VF_hot = max(0,0.46-0.0005*(TD-25)+0.08*(Io(k)-2));
        PD(k,1) = VF_hot*IDavg(k)+0.08*(1-D(k))*dIL(k)^2/12;
        Tnew = Ta+RthD*PD(k);
        Dchange(k,1) = abs(Tnew-TD);
        TD = Tnew;
        if Dchange(k) < 0.01
            break
        end
    end
    TjD(k,1) = TD;
    Diter(k,1) = n;

    % Inductor and capacitor losses
    Pcu(k,1) = ILrms(k)^2*RL;
    PL(k,1) = Pcu(k)+Pcore(k);
    TL(k,1) = Ta+RthL*PL(k);
    PC(k,1) = ICrms(k)^2*RC;
end

%% PLECS temperatures from the final results
TjQ_sim = [66.82; 67.44; 68.94; 51.33; 51.31; 51.28];
TjD_sim = [62.68; 74.01; 88.06; 51.16; 52.18; 53.50];
TL_sim = [86.3908; 87.1089; 88.7268; 50.9668; 51.8537; 53.6902];

%% thermal results at all operating points
Thermal = table(Vbat,Rload,PQ,Psw,PD,Pcu,Pcore,PL,PC,TjQ,TjQ_sim,TjD,TjD_sim,TL,TL_sim,Qiter,Diter,Qchange,Dchange);
disp(Thermal)
writetable(Thermal,'Thermal_Predictions.csv');

%% Worst case thermal table (29.4 V full load)
% loss breakdown in the report uses PLECS losses and current-based copper loss
k = 3;
PQ_sim = 0.0255751;
Psw_sim = 0.0932034;
PD_sim = 0.317195;
ILrms_sim = sqrt(1.99238^2+(2.14666-1.83797)^2/12);
Pcu_sim = ILrms_sim^2*RL;
Part = {'MOSFET'; 'Diode'; 'Inductor'};
Conduction_W = [PQ_sim; PD_sim; Pcu_sim];
Switching_core_W = [Psw_sim; 0; Pcore(k)];
Total_W = Conduction_W+Switching_core_W;
Rth = [RthQ; RthD; RthL];
Calculated_C = [TjQ(k); TjD(k); TL(k)];
Simulated_C = [TjQ_sim(k); TjD_sim(k); TL_sim(k)];
Rated_max_C = [150; 175; 125];
Limit_C = [125; 150; 125];
Margin_C = Limit_C-Simulated_C;
Error_pct = 100*abs(Calculated_C-Simulated_C)./abs(Calculated_C);
Worst = table(Part,Conduction_W,Switching_core_W,Total_W,Rth,Calculated_C,Simulated_C,Rated_max_C,Limit_C,Margin_C,Error_pct);
disp(Worst)
writetable(Worst,'Worst_Case_Thermal.csv');

%% heat sink check and auxiliary estimates
fprintf('Max allowed Rth: MOSFET %.2f K/W, diode %.2f K/W\n',75/Total_W(1),100/Total_W(2));
fprintf('Max temperature iteration count: MOSFET %d, diode %d\n',max(Qiter),max(Diter));
fprintf('Max temperature change in last iteration: %.4f C\n',max([Qchange; Dchange]));
fprintf('Max nominal capacitor loss = %.2f uW\n',max(PC)*1e6);
fprintf('Estimated driver and MCU temperature = %.2f C and %.2f C\n',Ta+0.1*112.5,Ta+0.05*88);
