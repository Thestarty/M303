# M303 | Six synthetic steering cases / 六组新合成算例

MATLAB + Simulink R2024b. Set the current folder to this directory in a fresh session. Run all cases or generate a single record. No TruckSim files or archived traces are required. Do not add multiple copies of M303 to the path.

在新的 MATLAB 会话中进入本目录。独立包已含算法，无需再添加其他版本路径。

```matlab
[summary, records] = run_cases();
[d, truth] = make_case(5);
out = run_M303(d);
plot(out.t, [d.r, d.rref]); legend('yaw rate','reference');
```

| ID | Case | Change / 变量 | What to inspect / 观察重点 |
|---|---|---|---|
|1|SkewPair|Unequal opposite steering lobes / 前快后慢与前慢后快的反向转向组合|Baseline event boundaries / 片段起止|
|2|ReverseAll|Negate the full reference / 全程参考反号|IV sign invariance / 工具变量整体反号不变性|
|3|ZeroReference|No reference despite steering / 有转向但参考恒零|Missing excitation of instrument / 工具变量无激励|
|4|GatePause|Disable IV on [8.24, 8.84) s / 中断 600 ms|Aborted segment and restart / 中断与重新起算|
|5|ReverseTail|Negate reference from 8.56 s / 仅后半段参考反号|Cancellation in cross products / 前后贡献抵消|
|6|WeakPair|Scale steering to 1.8% / 小幅转向|Start threshold / 是否触发|

## Construction / 构造

The generator integrates a planar bicycle model with constant longitudinal speed (47 km/h), mass 4280 kg, wheelbase 3.9 m, front axle to CG 1.83 m and yaw inertia 13650 kg·m². The front and rear axle cornering stiffnesses are 152 and 179 kN/rad with 43 and 71 ms relaxation. A constant 46 mm pneumatic trail generates aligning moments independently of the estimator GRU. An explicit midpoint method uses 2 ms steps and records at 20 ms. The instrument is speed × tan(steering) / wheelbase. The steering lobes peak at +1.64° and −1.09° before scaling.

简化模型仅考虑侧向和横摆运动及前后轴侧向力松弛，左右轮均分轴荷与轮胎力，固定垂向载荷，悬架上跳量为零。侧偏角按轮心速度方向减轮胎朝向计算。模型未模拟载荷转移、轮胎饱和、驾驶员或路面扰动。独立的常拖距力矩模型与 M303 的 GRU 存在模型差异，因此估计可能有偏。生成器参数为本组自行设定的假设值，不对应实车标定。参考量由转角生成，不能据此证明工具变量外生性。

## Reading results / 结果解释

Only d enters the estimator. truth is used separately to score a confirmed result. records{k} retains input, output and truth in memory. See [SIGNALS.md](SIGNALS.md) for interfaces. No saved outputs are required.

Starts 为进入辨识状态的次数，Rejects 只统计明确进入状态 6 的次数。使能中断会清空临时统计量，不一定出现状态 6。Izz_OK 表示是否确认。未确认时确认时间、惯量和误差保留 NaN。SignedError_pct 为 100 × (估计值 / 设定值 − 1)。各行共享同一简化车辆模型，不宜用作独立样本统计泛化性能。

全程将参考量乘 −1 时，IV 估计式分子与分母同时变号，绝对相关性和幅值触发条件不变。只反转一段时则可能改变相关性和确认结果。门限通过不保证估计无偏。

X_m and Y_m are the first confirmed CG coordinates. DX_mm and DY_mm are signed differences from the plant CG. Distance_mm is their Euclidean norm. 所有工况共用同一静态段。横向真值为零，请报告毫米误差，勿计算横向相对误差。
