# M303 | Truck planar CG and yaw inertia estimation

**Algorithm only.** Provide your own synchronized wheel and vehicle signals. No records, test cases, reference trajectories or benchmark results are distributed.

## MATLAB / Simulink

Developed with R2024b. Set the MATLAB current folder to this directory. Use `open_M303` to inspect the model or `out = run_M303(d);` to process a user-supplied structure. See [SIGNALS.md](SIGNALS.md) for the required fields, units and output flags. Sampling is fixed at 20 ms.

- M303.slx assembles wheel geometry, filtering, moment balance and estimation logic.
- M301CGConfirm20ms.m confirms stationary planar CG from wheel loads.
- M301TireMz20ms.m uses frozen parameters in M301_gru_runtime.mat to infer four aligning moments with separate recurrent states.
- M301SingleTurnIV20ms.m estimates yaw inertia using window-integrated moments and an external yaw-rate instrument.

Keep the original M301 dependency names. Check vehicle geometry, tire parameters, sign conventions and instrument validity before applying to another vehicle. Only report confirmed values. No license has been selected.

## 中文说明

本仓库仅提供 M303 算法及调用接口。请自备同步输入数据，按[信号表](SIGNALS.md)构造结构体 d，在 MATLAB 当前文件夹中执行 `out = run_M303(d);`。使用 `open_M303` 查看模型。

算法先根据静态轮荷确认平面质心，再将各轮力矩、GRU 预测的回正力矩和额外横摆力矩合成，通过单次转向工具变量法估计横摆转动惯量。请以 cg_ok 和 izz_ok 判断是否确认。采样周期固定为 20 ms，换车前需核对几何参数、轮胎特性、网络适用性和工具变量外生性。权重文件为推理依赖。尚未指定使用许可。
