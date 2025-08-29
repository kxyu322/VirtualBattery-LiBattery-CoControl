%% Refrigeration Cycle (Air Conditioning)

%% Hyper Parameters
StopTime = 3600;
eta_compressor = 0.85;
ONOFF = zeros(8);


%% Parameters
% for AC_function
Po = 500;
COP = 3.2;
C = 1e6;
R = 0.5;
T_env = 30;
T0 = 17;
Ts = 0.01;


% External Environment
% Air
T_env = 30;
P_env = 1;
G_env = 0;
RH_env = 0.5;

% House
T_set = [20,20,20,20,20,20,20,20];
T_delta = [2,1,2,2,4,0.5,1,3] * 2;
P_base = [0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2]*1000;
T_house_init = 22;
RH_house_init = 0.5;
house_L = 20;
house_W = 10;
house_H = 6;
roof_pitch = 40;

% All Tubes
duct_W = 0.4;

%% Model
open_system('Batteries')
%% Simulation Results from Scopes
set_param('Batteries','StopTime',int2str(StopTime));
simOut = sim('Batteries');

%% Simulation Results from Simscape Logging
% my_plot;