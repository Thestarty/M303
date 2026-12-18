# M303 signal reference / 信号表

Supply a scalar struct or MAT file with top-level fields. Use double column vector **t** in seconds, starting at 0 with 0.020 s spacing. All channels must be finite and synchronized, one row per sample. Four columns always mean **FL, FR, RL, RR** (左前、右前、左后、右后). Flags use 0/1. No automatic resampling.

## Inputs / 输入

| Port | Field | Columns | Unit | Meaning / 含义 |
|---:|---|---:|---|---|
|1|Fz|4|N|Positive vertical loads / 正值轮荷|
|2|Fx|4|N|Body longitudinal force, forward positive / 车身纵向力，向前为正|
|3|Fy|4|N|Body lateral force, left positive / 车身侧向力，向左为正|
|4|r|1|rad/s|Yaw rate, left turn positive / 横摆角速度|
|5|rref|1|rad/s|External yaw reference / 外部参考横摆角速度|
|6|cg_enable|1|flag|Enable stationary sampling / 静态质心采样使能|
|7|iv_enable|1|flag|Enable turn processing / 转向辨识使能|
|8|iv_reset|1|flag|Rearm inertia only / 复位惯量，保留质心|
|9|extra|1|N·m|Additional yaw moment, e.g. aerodynamic + external / 额外横摆力矩，不重复计入轮胎力矩|
|10|q|4|m|Wheel jounce / 车轮上跳量，单位 m|
|11|reset_all|1|flag|Reset CG, IV and GRU states / 复位质心、惯量与网络状态|
|12|alpha|4|deg|Tire slip angle / 轮胎侧偏角，沿用仿真 Alpha 符号|
|13|Fx_tire|4|N|Tire-frame longitudinal force / 轮胎系纵向力|
|14|Fy_tire|4|N|Tire-frame lateral force / 轮胎系侧向力|

For wheel heading relative to body δ, use Fx = Fx_tire cos δ − Fy_tire sin δ and Fy = Fx_tire sin δ + Fy_tire cos δ. Do not substitute measured yaw rate for the instrument.

静止时开启 cg_enable，质心确认后开启 iv_enable。保持完整静态段，转向后预留至少 0.5 s 的低横摆段和滤波衰减时间。改变采样周期需重新适配滤波、窗口、门限和网络时序。

## Outputs / 输出

Each field is aligned to out.t. CG uses the front axle center as longitudinal datum, x forward and y left. A CG behind the front axle has negative x. 质心在前轴之后时 x 为负，若报告距前轴向后的距离则取 −x。

| Port | Field | Meaning / 含义 |
|---:|---|---|
|1|cg|N × 2, [x,y] m / 平面质心|
|2|Izz|kg·m², candidate or locked value / 候选或锁定值|
|3|cg_ok|CG confirmed / 质心确认|
|4|izz_ok|Inertia confirmed / 惯量确认|
|5|cg_state|1 waiting, 2 confirmed / 等待、确认|
|6|iv_state|1 waiting, 2 active, 3 confirmed, 6 rejected / 等待、辨识、确认、拒绝|
|7|rho|Absolute normalized cross product of Z and D / 归一化互乘绝对值|
|8|accepted|Same as izz_ok in this version / 本版同惯量确认标志|
|9|spread|Range of last 11 valid candidates divided by current candidate / 近期候选相对极差|
|10|cg_time|CG lock time (s), −1 pending / 质心确认时间|
|11|izz_time|IV lock time (s), −1 pending / 惯量确认时间|
|12|Mz|N × 4, predicted aligning moments (N·m) / 各轮预测回正力矩|

Use confirmation flags before reporting values. Turn start requires |r filtered| or |rref| ≥ 0.01 rad/s for 10 samples. Both must fall to ≤ 0.004 rad/s for 25 samples to end the turn. Inertia stays locked until reset. Pulse iv_reset between turns to estimate again with the same CG. A full reset restarts internal time counters. Use out.t for absolute record time.

未确认时请分别记录等待、拒绝和未完成的片段。只对确认值计算误差，并单独报告确认率。
