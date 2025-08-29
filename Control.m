function Control(block)
    % 设置 S-function 的基本属性
    setup(block);
end
% --------------------------------------------------
% 设置 S-function 的基本信息
function setup(block)
    % 设置该 S-function 的输入和输出数量
    block.NumInputPorts  = 3;   % 3 个输入信号
    block.NumOutputPorts = 2;   % 2 个输出信号

    % 设置输入和输出信号的属性
    % inport 1
    block.InputPort(1).Dimensions = 3*8;    % 8 acs * 3 signals
    block.InputPort(1).DatatypeID = 0;      % double
    block.InputPort(1).DirectFeedthrough = true; 
    % inport 2
    block.InputPort(2).Dimensions = 8*3;    % 8 acs * 3 signals
    block.InputPort(2).DatatypeID = 0;      % double
    block.InputPort(2).DirectFeedthrough = true; 
    % inport 3
    block.InputPort(3).Dimensions = 1;      % AGC signal
    block.InputPort(3).DatatypeID = 0;      % double
    block.InputPort(3).DirectFeedthrough = true; 
    
    % outport 1
    block.OutputPort(1).Dimensions = 8;     % 8 acs
    block.OutputPort(1).DatatypeID = 0;     % double
    % outport 2
    block.OutputPort(2).Dimensions = 1;     % Power
    block.OutputPort(2).DatatypeID = 0;     % double
    
    % 设置该 S-function 每次仿真步骤执行的时间
    block.SampleTimes = [4 0]; % AGC at 0.25hz
    
    % 设置该 S-function 的初始化函数
    block.RegBlockMethod('PostPropagationSetup', @PostPropagationSetup);
    block.RegBlockMethod('Outputs', @Output); % 定义输出方法
    block.RegBlockMethod('InitializeConditions', @InitializeConditions); % 初始化条件

end

% --------------------------------------------------
% 定义输出信号的处理函数
function Output(block)
    % allocate memory
    pi_on = zeros(8,1);
    pi_off = zeros(8,1);
    P_on = zeros(8,1);
    P_base = zeros(8,1);
    P_off = zeros(8,1);
    T_house = zeros(8,1);
    T_set = zeros(8,1);
    T_delta = zeros(8,1);

    % 从输入端口获取信号
    % port1
    u1 = block.InputPort(1).Data;
    for i = 1:8
        P_on(i) = u1(1 + (i - 1)*3);    % 现在使用的功率
        T_house(i) = u1(1 + (i - 1)*3); % 房间温度
    end
    % port2
    u1 = block.InputPort(2).Data;
    T_set = u1(1:8);                    
    T_delta = u1(9:9+7);
    P_base = u1(9+8:9+8+7);
    % port 3
    agc = block.InputPort(3).Data;

    % ONOFF status from static memory
    ONOFF = zeros(1,8);
    for i = 1:length(ONOFF)
        ONOFF(i) = block.Dwork(1).Data(i);
    end

    % main algorithm
    p_delta = agc - sum(P_on - P_base);
    if p_delta > 0  % charge the battery, turn on some ac
        pi_off = CreateStackOFF(T_house, T_set, T_delta, ONOFF); % index for off acs to be tunred on
        for i = pi_off  
            if p_delta - P_base(i) >= 0         % if turning ac i on is not enough
                p_delta = p_delta - P_base(i);  % turn ac i on
                block.Dwork(1).Data(i) = 1;
            else                                % if turning ac 1:i on is enough
                p_delta = p_delta - P_base(i);
                block.Dwork(1).Data(i) = 1;             % turn ac i on
                break;                          % don't turn the next ac on
            end
        end
        if p_delta <= 0
            % accomodate successfully
        end
    else    % discharge the battery, turn off some ac
        pi_on = CreateStackON(T_house, T_set, T_delta, ONOFF);
        for i = pi_on
            if p_delta + P_on(i) <= 0
                p_delta = p_delta + P_base(i);  % turn ac i off
                block.Dwork(1).Data(i) = 0;
            else
                p_delta = p_delta + P_base(i);  % turn ac i off
                block.Dwork(1).Data(i) = 0;
                break;
            end
        end
        if p_delta >= 0
            % accomodate successfully
        end
    end
    
    % 将处理后的数据写入到输出端口
    block.OutputPort(1).Data = block.Dwork(1).Data;
    block.OutputPort(2).Data = agc - p_delta;
end

function result = CreateStackON(T_house, T_set, T_delta, ONOFF)
    a = (T_house - (T_set - T_delta/2))./T_delta .* ONOFF';   % temp diff of off ac is set to 0
    index = 1:length(ONOFF);    % index for all acs
    a = a(a ~= 0);              % temp diff for on_ac
    index = index(a ~= 0);      % index for on_ac
    [~, idx] = sort(a);         % idx is index for ascending a, in range of on size
    result = index(idx);        % index is for ascending a, in range of onoff size
end

function result = CreateStackOFF(T_house, T_set, T_delta, ONOFF)
    ONOFF = ~ONOFF;
    a = ((T_set + T_delta/2) - T_house)./T_delta .* ONOFF';   % temp diff of on ac is set to 0
    index = 1:length(ONOFF);    % index for all acs
    a = a(a ~= 0);              % temp diff for off_ac
    [~, idx] = sort(a);         % idx is index for ascending a, in range of on size
    result = index(idx);        % index is for ascending a, in range of onoff size
end

function PostPropagationSetup(block)
    % 定义工作变量，模拟静态逻辑数组变量
    block.NumDworks = 1;  % 需要一个工作变量
    block.Dwork(1).Name = 'static_logical_array';  % 工作变量的名称
    block.Dwork(1).Dimensions = 8;  % 工作变量的维度：8个元素
    block.Dwork(1).DatatypeID = 0;  % 数据类型为double
    block.Dwork(1).Complexity = 'Real';  % 实数类型（逻辑类型通常为实数）
    block.Dwork(1).UsedAsDiscState = true;  % 用作离散状态
end

% 在此方法中初始化工作变量
function InitializeConditions(block)
    % 初始化工作变量为逻辑型数组，初始值为 false
    block.Dwork(1).Data = zeros(1, 8);  % 初始值为 false 数组
end
