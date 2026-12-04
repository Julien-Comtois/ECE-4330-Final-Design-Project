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
C = 6.5e-6;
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
    dVo(k,1) = dIL(k)/(8*fs*C)+dIL(k)*RC;

    % switching loss, average current and peak/valley estimates
    Psw_avg(k,1) = 0.5*Vin(k)*Io(k)*(tr+tf)*fs;
    Psw(k,1) = 0.5*(Vbat(k)+VF)*fs*(ILmin(k)*tr+ILmax(k)*tf);

    % MOSFET temperature iteration
    TQ = 100;
    for n = 1:100
        Rds_hot = 0.0081*(1+0.006*(TQ-25));
        PQ(k,1) = IQrms^2*Rds_hot;
        Tnew = Ta+RthQ*(PQ(k)+Psw(k));
        change = abs(Tnew-TQ);
        TQ = Tnew;
        if change < 0.01
            break
        end
    end
    TjQ(k,1) = TQ;

    % diode temperature iteration
    TD = 100;
    for n = 1:100
        VF_hot = max(0,0.46-0.0005*(TD-25)+0.08*(Io(k)-2));
        PD(k,1) = VF_hot*IDavg(k)+0.08*(1-D(k))*dIL(k)^2/12;
        Tnew = Ta+RthD*PD(k);
        change = abs(Tnew-TD);
        TD = Tnew;
        if change < 0.01
            break
        end
    end
    TjD(k,1) = TD;

    % Inductor and capacitor losses
    Pcu(k,1) = ILrms(k)^2*RL;
    PL(k,1) = Pcu(k)+Pcore(k);
    TL(k,1) = Ta+RthL*PL(k);
    PC(k,1) = ICrms(k)^2*RC;
end

%% PLECS measurements from FINAL RESULTS.pdf
Vo_min = [18.0253; 17.9771; 17.9133; 18.3198; 18.2836; 18.2350];
Vo_max = [18.0381; 18.0016; 17.9529; 18.3329; 18.3083; 18.2747];
Vo_sim = [18.0301; 17.9872; 17.9314; 18.3247; 18.2937; 18.2532];
ILmin_sim = [1.95344; 1.90276; 1.83797; 0.203345; 0.157557; 0.0989288];
ILmax_sim = [2.05313; 2.09422; 2.14666; 0.305549; 0.350436; 0.407982];
ILavg_sim = [2.00334; 1.99858; 1.99238; 0.254509; 0.254079; 0.253516];
ICrms_sim = [0.0287716; 0.055243; 0.0890589; 0.0295163; 0.055694; 0.0892285];
D_sim = [0.880495; 0.770026; 0.628144; 0.876828; 0.767227; 0.626285];
Pin_sim = [36.8661; 36.7817; 36.671; 4.68369; 4.67656; 4.66744];
Pout_sim = [36.1205; 35.9488; 35.7262; 4.6638; 4.64806; 4.62748];
PQ_sim = [0.0358137; 0.0312817; 0.0255751; 0.000539941; 0.000486979; 0.000424506];
Psw_sim = [0.0697067; 0.0780884; 0.0932034; 0.00779861; 0.00772227; 0.00760129];
PD_sim = [0.105685; 0.200148; 0.317195; 0.00963843; 0.0181897; 0.0292125];
TjQ_sim = [66.82; 67.44; 68.94; 51.33; 51.31; 51.28];
TjD_sim = [62.68; 74.01; 88.06; 51.16; 52.18; 53.50];
TL_sim = [86.3908; 87.1089; 88.7268; 50.9668; 51.8537; 53.6902];

%% ripple and efficiency
Pout = Vo.*Io;
Ploss = PQ+Psw+PD+PL+PC;
eta = 100*Pout./(Pout+Ploss);
dIL_sim = ILmax_sim-ILmin_sim;
dVo_sim = Vo_max-Vo_min;
ILrms_sim = sqrt(ILavg_sim.^2+dIL_sim.^2/12);
Pcu_sim = ILrms_sim.^2*RL;
PL_sim = Pcu_sim+Pcore;
PC_sim = ICrms_sim.^2*RC;
Ploss_sim = PQ_sim+Psw_sim+PD_sim+PL_sim+PC_sim;
eta_sim = 100*Pout_sim./(Pout_sim+Ploss_sim);
% second efficiency calculation adds losses not in electrical input power
eta_check = 100*Pout_sim./(Pin_sim+Psw_sim+Pcore);

%% Table IV and supporting simulation results
Performance = table(Vbat,Rload,Vo,Vo_sim,dVo*1000,dVo_sim*1000,dIL*1000,dIL_sim*1000,eta,eta_sim,'VariableNames',{'Vbat','Rload','Vo_calc_V','Vo_sim_V','Vripple_calc_mV','Vripple_sim_mV','ILripple_calc_mA','ILripple_sim_mA','eta_calc_pct','eta_sim_pct'});
disp(Performance)
writetable(Performance,'Steady_State_Comparison.csv');
Simulation = table(Vbat,Rload,Vo_sim,dVo_sim,ILmin_sim,ILmax_sim,ILrms_sim,D_sim,Ploss_sim,eta_sim,eta_check);
writetable(Simulation,'Final_Simulation_Results.csv');
fprintf('Max efficiency check difference = %.5f percentage points\n',max(abs(eta_sim-eta_check)));

%% percentage differences (relative to calculation)
Calc = [D Vo dVo dIL ILmin ILmax Io ILrms ICrms Pout PQ Psw_avg Psw PD Pcu Pcore PL PC Ploss eta TjQ TjD TL];
Sim = [D_sim Vo_sim dVo_sim dIL_sim ILmin_sim ILmax_sim ILavg_sim ILrms_sim ICrms_sim Pout_sim PQ_sim Psw_sim Psw_sim PD_sim Pcu_sim Pcore PL_sim PC_sim Ploss_sim eta_sim TjQ_sim TjD_sim TL_sim];
Names = {'Duty','Vo_V','Vripple_V','ILripple_A','ILmin_A','ILmax_A','ILavg_A','ILrms_A','ICrms_A','Pout_W','MOScond_W','MOSsw_avg_W','MOSsw_refined_W','Diode_W','Lcu_W','Lcore_AC_W','Ltotal_W','Cap_W','Ploss_W','Efficiency_pct','TjMOS_C','TjDiode_C','Tind_C'};
row = 0;
for k = 1:6
    for j = 1:length(Names)
        row = row+1;
        Battery_V(row,1) = Vbat(k);
        Load_Ohm(row,1) = Rload(k);
        Quantity{row,1} = Names{j};
        Calculated(row,1) = Calc(k,j);
        Simulated(row,1) = Sim(k,j);
        Error_pct(row,1) = 100*abs(Sim(k,j)-Calc(k,j))/abs(Calc(k,j));
    end
end
Comparison = table(Battery_V,Load_Ohm,Quantity,Calculated,Simulated,Error_pct);
writetable(Comparison,'Predicted_vs_Simulated.csv');
disp(Comparison(Comparison.Error_pct>5,:))

%% nominal load step, 6.5 uF (equation 12)
alpha = 1/(2*9*C);
wd = sqrt(1/(L*C)-alpha^2);
tmin = atan(wd/alpha)/wd;
dip = 1.75/(C*wd)*exp(-alpha*tmin)*sin(wd*tmin);
dip_sim = 18.2937-12.3003;
fprintf('Load step dip: %.4f V calculated, %.4f V simulated, %.3f%% error\n',dip,dip_sim,100*abs(dip_sim-dip)/dip);

%% Table VI
Quantity = {'Vo_V_29p4_LL'; 'ILripple_mA_29p4_LL'; 'Vripple_mV_29p4_LL'; 'Load_step_dip_V'; 'Hottest_Tj_C'; 'Efficiency_pct_24_FL'};
Calculated = [Vo(6); dIL(6)*1000; dVo(6)*1000; dip; TjD(3); eta(2)];
Simulated = [Vo_sim(6); dIL_sim(6)*1000; dVo_sim(6)*1000; dip_sim; TjD_sim(3); eta_sim(2)];
Error_pct = 100*abs(Simulated-Calculated)./abs(Calculated);
TableVI = table(Quantity,Calculated,Simulated,Error_pct);
disp(TableVI)
writetable(TableVI,'Report_Comparison.csv');

%% component rating checks
% conservative steady-state peak and extra 5.6 uF transient measurements
Ipeak = [2.17828; 2.73559];
Isat = 3.656;
fprintf('Required Isat: %.4f A steady state, %.4f A transient\n',1.25*Ipeak(1),1.25*Ipeak(2));
fprintf('Analyzer current margins: %.2f%% and %.2f%% (conditional)\n',100*(Isat/Ipeak(1)-1),100*(Isat/Ipeak(2)-1));
fprintf('Max nominal RMS current = %.4f A\n',max(ILrms_sim));
fprintf('Min voltage ratings: MOSFET %.2f V, diode %.2f V, capacitor %.2f V\n',1.5*29.84,1.5*29.29,1.5*26.62);
fprintf('Min diode average current rating = %.3f A\n',1.5*max((1-D_sim).*ILavg_sim));
fprintf('Gate drive power = %.2f mW; min off time = %.3f us\n',11.1e-9*10*fs*1000,(1-max(D_sim))/fs*1e6);
fprintf('PWM timer counts = %.1f\n',64e6/fs);

%% conservative steady state results at 29.4 V (FINAL RESULTS.pdf)
% L = 121.5 uH, C = 5 uF, RL = 173 mOhm
Vo_worst = [17.8897; 18.2488];
Vripple_worst = [17.9242-17.8606; 18.2833-18.2196];
ILmin_worst = [1.79699; 0.0624841];
ILmax_worst = [2.17828; 0.444221];
ILripple_worst = ILmax_worst-ILmin_worst;
Worst = table([9;72],Vo_worst,Vripple_worst*1000,ILmin_worst,ILmax_worst,ILripple_worst,'VariableNames',{'Rload','Vo_V','Vripple_mV','ILmin_A','ILmax_A','ILripple_A'});
disp(Worst)
writetable(Worst,'Conservative_Steady_State.csv');
