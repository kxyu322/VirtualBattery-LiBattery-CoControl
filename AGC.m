function AGC(block)
    % 设置 S-function 的基本属性
    setup(block);
end
% --------------------------------------------------
% 设置 S-function 的基本信息
function setup(block)
    % 设置该 S-function 的输入和输出数量
    block.NumInputPorts  = 1;   % 1 个输入信号
    block.NumOutputPorts = 1;   % 1 个输出信号

    % 设置输入和输出信号的属性
    % inport 1
    block.InputPort(1).Dimensions  = 3600/4 + 10;     % 3600s, 900 AGCs
    block.InputPort(1).DatatypeID = 0;     % 默认数据类型为 double
    block.InputPort(1).DirectFeedthrough = true; % 表示输入信号直接反馈
    
    % outport 1
    block.OutputPort(1).Dimensions = 1;     % 每个输出信号是1维的
    block.OutputPort(1).DatatypeID = 0;     % 默认数据类型为 double
    
    % 设置该 S-function 每次仿真步骤执行的时间
    block.SampleTimes = [4 0]; % AGC at 0.25hz
    
    % 设置该 S-function 的初始化函数
    block.RegBlockMethod('PostPropagationSetup', @PostPropagationSetup);
    block.RegBlockMethod('Outputs', @Output); % 定义输出方法
    block.RegBlockMethod('InitializeConditions', @InitializeConditions); % 初始化条件

end

function Output(block)
    block.OutputPort(1).Data = block.InputPort(1).Data(block.Dwork(1).Data);
    block.Dwork(1).Data = block.Dwork(1).Data + 1;
    if(block.Dwork(1).Data == 900)
        block.Dwork(1).Data = block.Dwork(1).Data;
    end
end

function PostPropagationSetup(block)
    % 定义工作变量，模拟静态逻辑数组变量
    block.NumDworks = 1;  % 需要一个工作变量
    block.Dwork(1).Name = 'static_logical_array';  % 工作变量的名称
    block.Dwork(1).Dimensions = 1;  % 工作变量的维度：1
    block.Dwork(1).DatatypeID = 0;  % 数据类型为double
    block.Dwork(1).Complexity = 'Real';  % 实数类型（逻辑类型通常为实数）
    block.Dwork(1).UsedAsDiscState = true;  % 用作离散状态
end


% 在此方法中初始化工作变量
function InitializeConditions(block)
    % 初始化工作变量，推迟到仿真开始时
    block.Dwork(1).Data = 1;  % 初始值
end