clear; clc;

%% design values
Vo = 18;
Vin = 29.4;
Io = 2;
D = Vo/Vin;
fs = [100e3; 150e3];
L = [220e-6; 150e-6];
C = 6.5e-6;
RC = 0.006;
Rds = 0.0103;
VF = 0.43;
tr = 18e-9;
tf = 4e-9;

%% Inductor data from Coilcraft
% MSS1812T-224 and MSS1583-154, respectively
RL = [0.0943; 0.151];
Pind = [0.429; 0.658];
Tind = [70; 89];
length_mm = [18.3; 15.5];
width_mm = [18.3; 15.5];
height_mm = [12.25; 8.6];
price = [6.62; 3.75]; % single unit prices
area = length_mm.*width_mm;
volume = area.*height_mm;
parts_cost = price + 2.29 + 0.59 + 0.73 + 2.94 + 1.61;

%% L and C sizing
Lmin = Vo*(1-D)./(fs*0.4);
dIL = Vo*(1-D)./(L.*fs);
Cmin = dIL./(8*fs.*(0.18-dIL*RC));
dVo = dIL./(8*fs*C)+dIL*RC;
dIL_tol = Vo*(1-D)/(135e-6*150e3);
Cmin_tol = dIL_tol/(8*150e3*(0.18-dIL_tol*RC));
ILmin_light = 0.25-dIL/2;

%% full load losses
ILrms = sqrt(Io^2+dIL.^2/12);
Pmos = D*ILrms.^2*Rds;
Psw = 0.5*Vin*Io*(tr+tf)*fs;
Pdiode = VF*(1-D)*Io;
Pcu = ILrms.^2.*RL;
Pcore = Pind-Pcu;
Pcap = (dIL/sqrt(12)).^2*RC;
Ploss = Pmos+Psw+Pdiode+Pind+Pcap;
eta_FL = 100*Vo*Io./(Vo*Io+Ploss);

%% Light load estimate
% same ripple, diode drop and core loss as full load
Io = 0.25;
ILrms_LL = sqrt(Io^2+dIL.^2/12);
Pmos_LL = D*ILrms_LL.^2*Rds;
Psw_LL = 0.5*Vin*Io*(tr+tf)*fs;
Pdiode_LL = VF*(1-D)*Io;
Pind_LL = ILrms_LL.^2.*RL+Pcore;
Ploss_LL = Pmos_LL+Psw_LL+Pdiode_LL+Pind_LL+Pcap;
eta_LL = 100*Vo*Io./(Vo*Io+Ploss_LL);

%% results for Table I
Frequency = table(fs/1e3,Lmin*1e6,Cmin*1e6,L*1e6,length_mm,width_mm,height_mm,area,volume,Pind,Tind,Psw*1e3,Ploss,eta_FL,eta_LL,price,parts_cost,'VariableNames',{'fs_kHz','Lmin_uH','Cmin_uF','L_uH','Length_mm','Width_mm','Height_mm','Area_mm2','Volume_mm3','Pind_W','Tind_C','Psw_mW','Ploss_W','eta_FL_pct','eta_LL_pct','Inductor_price_USD','Total_price_USD'});
disp(Frequency)
writetable(Frequency,'Frequency_Comparison.csv');
fprintf('Minimum C at 135 uH and 150 kHz = %.3f uF\n',Cmin_tol*1e6);
fprintf('Nominal 150 kHz ripple = %.4f A, %.2f mV, light load valley = %.4f A\n',dIL(2),dVo(2)*1000,ILmin_light(2));
fprintf('Area reduction = %.2f%%, volume reduction = %.2f%%\n',100*(1-area(2)/area(1)),100*(1-volume(2)/volume(1)));
fprintf('Cost savings = $%.2f, full load efficiency difference = %.2f points\n',price(1)-price(2),eta_FL(1)-eta_FL(2));

%% second tradeoff
ripple_pct = [30; 20];
ripple_A = 2*ripple_pct/100;
L_required_uH = Vo*(1-D)./(150e3*ripple_A)*1e6;
ILmin_light_A = 0.25-ripple_A/2;
Tradeoff = table(ripple_pct,ripple_A,L_required_uH,ILmin_light_A);
disp(Tradeoff)
writetable(Tradeoff,'Ripple_Tradeoff.csv');
