%% Load data
Data = readtable("rto-regulation-signal-08-2024.xlsx", 'Sheet','Dynamic');
data = Data.Var2(2:2:3600/2 + 20);
t = 0:2:(length(data)-1)*2;

Batteries_run();

% 示例数据，假设横轴是秒数

% 绘制图形


% 将横轴刻度转换为小时:分钟:秒的格式