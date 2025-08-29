function AC_function(block)
% AC_COOLING_SFUNCTION  Level-2 MATLAB S-Function to simulate an air-conditioner cooling a room.
%
%   Input :
%       ON_OFF  – scalar (0/1) switch signal for the air-conditioner.
%
%   Outputs:
%       P        – electrical power consumed by the A/C [W]
%       T_house  – indoor (room) temperature             [°C]
%       T_env    – outdoor (environment) temperature     [°C]
%
%   Dialog parameters (in this order):
%       1) Po     – rated electrical power of the A/C (W)
%       2) COP    – coefficient of performance (dimensionless)
%       3) C      – thermal capacity of the room (J/°C)
%       4) R      – thermal resistance room↔environment (°C/W)
%       5) T_env  – ambient temperature (°C)
%       6) T0     – initial indoor temperature (°C)
%       7) Ts     – discrete sample time (s)
%
%   The model is a first-order lumped thermal RC network with Euler
%   integration.
% -------------------------------------------------------------------------

    setup(block);

end

% -------------------------------------------------------------------------
function setup(block)

    % Register I/O ports
    block.NumInputPorts  = 1;
    block.NumOutputPorts = 3;

    % Input port 1 : ON_OFF
    block.InputPort(1).Dimensions        = 1;
    block.InputPort(1).DatatypeID        = 0;  % double
    block.InputPort(1).DirectFeedthrough = true;

    % Output ports : P, T_house, T_env
    for k = 1:3
        block.OutputPort(k).Dimensions = 1;
        block.OutputPort(k).DatatypeID = 0;    % double
    end

    % Dialog parameters
    block.NumDialogPrms = 7;

    % Sample time
    Ts = block.DialogPrm(7).Data;
    block.SampleTimes = [Ts, 0];

    % Compliance
    block.SimStateCompliance = 'DefaultSimState';

    % Register methods
    block.RegBlockMethod('PostPropagationSetup', @PostPropagationSetup);
    block.RegBlockMethod('InitializeConditions', @InitializeConditions);
    block.RegBlockMethod('Outputs',              @Outputs);
    block.RegBlockMethod('Update',               @Update);

end

% -------------------------------------------------------------------------
function PostPropagationSetup(block)
    % Discrete state: indoor temperature
    block.NumDworks = 1;
    block.Dwork(1).Name            = 'T_house';
    block.Dwork(1).Dimensions      = 1;
    block.Dwork(1).DatatypeID      = 0;    % double
    block.Dwork(1).Complexity      = 'Real';
    block.Dwork(1).UsedAsDiscState = true;
end

% -------------------------------------------------------------------------
function InitializeConditions(block)
    % Set initial temperature
    T0 = block.DialogPrm(6).Data;
    block.Dwork(1).Data = T0;
end

% -------------------------------------------------------------------------
function Outputs(block)
    ON   = block.InputPort(1).Data;    % 0 / 1

    Po   = block.DialogPrm(1).Data;    % rated power
    Tenv = block.DialogPrm(5).Data;    % outdoor temperature

    Th   = block.Dwork(1).Data;        % current indoor temperature

    % Power consumption
    P = ON * Po;

    % Write outputs
    block.OutputPort(1).Data = P;
    block.OutputPort(2).Data = Th;
    block.OutputPort(3).Data = Tenv;
end

% -------------------------------------------------------------------------
function Update(block)
    % Read state & inputs
    Th_prev = block.Dwork(1).Data;      % previous indoor temperature
    ON      = block.InputPort(1).Data;

    % Parameters
    Po   = block.DialogPrm(1).Data;
    COP  = block.DialogPrm(2).Data;
    C    = block.DialogPrm(3).Data;
    R    = block.DialogPrm(4).Data;
    Tenv = block.DialogPrm(5).Data;
    Ts   = block.DialogPrm(7).Data;

    % Heat fluxes (positive adds heat to the room)
    Q_env  = (Tenv - Th_prev) / R;          % from environment
    Q_cool = ON * COP * Po;                 % removed by A/C (cooling)

    % Euler temperature update
    dT = Ts / C * (Q_env - Q_cool);
    Th_new = Th_prev + dT;

    % Save new state
    block.Dwork(1).Data = Th_new;
end