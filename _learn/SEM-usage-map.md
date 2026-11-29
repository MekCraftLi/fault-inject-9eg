# fault-9eg 里 SEM IP 的使用链

面向"学 IP 使用、不学 IP 实现"。所有 `文件:行号` 都指向本工程当前内容。

---

## 0. 这个工程在做什么

一颗 **ZU9EG**（`xczu9eg-ffvb1156-2-i`，见 `sem_ultra_0.xci:36-41`）上的**软错误注入试验台**：

1. PS 通过 AXI 写一块 BRAM，PL 里的 `bram_ctrl` 把写入解成寄存器（参数、注入周期、帧地址、控制位）；
2. `fim` 数到第 N 个周期，产生一个 `inject_pulse`；
3. 这个脉冲直接当 SEM 的 `command_strobe`，把 44 位命令字打进去；
4. SEM 在配置存储器里翻转一位（frame / word / bit 由命令字指定）；
5. SEM 的 `status_*` 引脚回读进 `bram_ctrl`，PS 读出状态；
6. DUT（一个加法器）被关在一个 pblock 里，用 logic location file 把它的逻辑映射到具体帧地址。

所以你要学的"IP 使用"，就是这条链上**每一段的接口契约**。

---

## 1. 六层链

### L0 · IP 配置（`fault-9eg.srcs/sources_1/ip/sem_ultra_0/sem_ultra_0.xci`）

| 参数 | 值 | 含义 |
|---|---|---|
| `MODE` (`:10`) | `mitigation_and_testing` | 既能纠错，也允许注错（只选 mitigation 就不能注错） |
| `ENABLE_CLASSIFICATION` (`:12`) | `false` | 不做错误分类（省逻辑，但丢掉"几位错/是否可纠"的细分） |
| `CLOCK_PERIOD` (`:11`) | `125000` | 见 Q1，和时钟频率对不上 |
| `LOCATE_CONFIG_PRIM` (`:13`) | `example_design` | 配置原语由示例设计提供 → 所以顶层例化的是 `*_support` |
| `c_has_error_injection` (`:20`) | `1` | 注错功能已生成 |
| `c_command_code_width` (`:24`) | `44` | UltraScale+ 的命令字是 44 位（UltraScale 是 40 位） |
| `c_fecc_far_width` (`:25`) | `27` | 帧地址宽度 |

**学这一层的意义**：`MODE` + `c_has_error_injection` 决定了 L2 的命令表里哪些命令有效。手册 p.72 表 27 每个命令后面都标了"valid for ... modes only"。

### L1 · 例化与时钟（`top.v:137-165`）

```
sem_ultra_0_support sem_support_inst (
    .icap_clk(pl_clk),          // 与 BRAM/AXI 同一时钟域
    .uart_tx(),                 // 悬空
    .uart_rx(1'b1),             // 拉高
    .command_strobe(inject_pulse),
    .command_code(command_code),
    ...
```

三个使用要点：

- **例化的是 `_support` 而不是 IP 核本身**。`_support` 里包了配置原语（ICAP）与辅助逻辑，`sem_ultra_0_cfg.v` 里是生成的常量。手册 p.124 的示例设计就是这个结构。
- **`icap_clk` 与命令产生逻辑必须同源**（这里都是 `pl_clk`）。跨时钟域直接打 `command_strobe` 会偶发丢命令。
- **UART 被关掉**（tx 悬空、rx 拉高）→ 见 Q3，这决定了你能观测到什么。

### L2 · 命令通道（`top.v:49-51` + `drivers/sem-device.hpp:118`）

RTL 里这一行拼出 44 位：

```verilog
assign command_code = {ia_upper[7:4], ia_upper[3:0], 4'b0000, ia_lower[31:0]};
```

对照手册 p.72 表 27，**UltraScale+ 注错命令的格式是**：

```
1100 0000 0000 | ss | LLLLLLLLLLLLLLLLLL | wwwwwww | bbbbb
   (12 位操作码)  SLR     18 位帧地址      7 位字地址  5 位位地址
```

RTL 的高 12 位 = `ia_upper[7:0]` + `4'b0000`。所以只有当软件把 `ia_upper` 写成 **0xC0** 时，高 12 位才正好是 `1100 0000 0000`。驱动里确实写的是 `SemCmd::InjectErr`（`sem-device.hpp:118` 注释标 0xC0）。

低 32 位 = `{ss[2], L[18], W[7], B[5]}`，所以软件传进来的 `lfaAddress` 必须是**已打包好的**：`[31:30]=SLR`、`[29:12]=帧`、`[11:5]=字`、`[4:0]=位`。

> **这一层是本工程最值得学的地方**：一个 44 位寄存器对，同时承载"操作码"和"地址"，因此不用为每种命令单独开寄存器。`ia_upper` 换个值就是另一条命令：

| `ia_upper` | 命令（手册 p.72） | 有效状态 |
|---|---|---|
| `0xC0` | 注错（LFA 寻址） | Idle |
| `0xE0` | 切到 Idle | Observation / Detect only |
| `0xA0` | 切到 Observation | Idle |
| `0xF0` | 切到 Detect only | Idle |
| `0xD0` | 诊断扫描 | Idle |
| `0xB0` | 软件复位 | Idle |

驱动就是这么用的：`enterIdle()` 写 0xE0（`:76`），`enterObservation()` 写 0xA0（`:94`）。

### L3 · 状态通道（`top.v:95-101` + `bram_ctrl.v`）

`status_*` 十个引脚全部接进 `bram_ctrl`，PS 从 `0x24` 读一个组合字（`sem-device.hpp:32`），`parseSemState()` 解成枚举。

**关键认知**：这些是**电平/脉冲**，不是错误报告。它们告诉你"正在扫描 / 刚纠错 / 刚初始化 / 不可纠"，但**不告诉你哪个帧出的错**——那需要 UART 报告或 AXI 接口（手册 p.55 接口、p.148 示例日志）。

### L4 · PS 驱动（`fault-test-ps/drivers/sem-device.hpp`）

| 偏移 | 名称 | 作用 |
|---|---|---|
| `0x00` | `IaLower` | 低 32 位（打包后的 SLR/帧/字/位） |
| `0x04` | `IaUpper` | 高 8 位（操作码） |
| `0x08` | `InjStrobe` | 注入选通（本设计实际由 FIM 的 `inject_pulse` 驱动，不是这个寄存器） |
| `0x0C` | `InjEnable` | 注入总使能 / DUT 时钟使能 |
| `0x10` | `ResetRtl` | 软复位，写 1→0 会重启 FIM 计数 |
| `0x14` | `ExecutionLen` | FIM 执行周期 |
| `0x18` | `InjCycle` | FIM 注入周期 |
| `0x24` | `Status` | 状态组合字 |

驱动的"下发一条命令"= 写 `ia_upper` + `ia_lower` + 配 FIM + 触发 `reset_rtl` 脉冲，然后等 20–50 ms。

### L5 · 测试编排（`fault-test-ps/test/`）

`fault_test_orchestrator.hpp` 负责一轮轮跑；`policies/` 决定注哪些帧：

- `single_far_policy.hpp`：只注一个地址
- `range_for_policy.hpp`：连续区间
- `table_far_policy.hpp` + `application/ebd_table.h`：按表注（预先生成的目标列表）

### L6 · 自动化（`extract_pblock.tcl`、`pblock.xdc`、`capture_and_run.py`）

- `pblock.xdc`：`BITSTREAM.SEU.ESSENTIALBITS YES` + `DONT_TOUCH dut_inst` + 把 DUT 限制在 `SLICE_X22Y0:SLICE_X23Y59`
- `extract_pblock.tcl`：打开 routed dcp，列出 DUT 占用的 site/tile，然后 `write_bitstream -logic_location_file` 生成 `.ll`
- `.ll` → 再用脚本（`extract_adder_targets.py`）算出 (frame, word, bit) → 填进 `lfaAddress`
- `capture_and_run.py`：开 COM9/115200 收 UART，再用 `xsdb` 通过 JTAG 下载并跑

**为什么要把 DUT 关进 pblock**：`write_bitstream -logic_location_file` 会给出整个设计的映射（几万条）。先把 DUT 限在一个小区域，才能把"要注的目标"缩小到几十个帧，否则根本没法做实验设计。

---

## 2. 已核对无误的两件事

1. **命令字对齐正确**：`ia_upper=0xC0` + `4'b0000` 恰好拼出 UltraScale+ 注错命令的 12 位操作码 `1100 0000 0000`（对照手册 p.72 表 27）。这不是巧合，是驱动与 RTL 的隐式契约——**改任何一边都要两边一起改**。
2. **低 32 位的位域与手册一致**：SLR(2) + 帧(18) + 字(7) + 位(5) = 32。

## 3. 六个待核对问题（这就是你的学习清单）

| # | 问题 | 证据 | 去哪查 |
|---|---|---|---|
| Q1 | `CLOCK_PERIOD=125000`（ps → 8 MHz）但 `clk_intf` 报 `FREQ_HZ=100000000`，两者矛盾。SEM 的 `icap_clk` 到底该跑多少？ | `sem_ultra_0.xci:11` vs `:107` | p.24 性能、p.115 约束 |
| Q2 | `inject_pulse` 只由 FIM 周期触发，**不看 `command_busy`、也不看 `status_observation`**。若此刻 SEM 正在扫描（非 Idle），这条注错命令会被静默丢弃吗？ | `top.v:154`、`top.v:106-120` | p.71、p.72（valid when Idle） |
| Q3 | UART 被关掉后，PS 只能看到 status 电平。**错误地址 / syndrome 从哪来**？是不是这个实验只需要"计数 + 时序"，不需要报错内容？ | `top.v:151-152` | p.55、p.148 日志 |
| Q4 | `cap_gnt` 恒接 1、`cap_rel` 恒 0。若同时做部分重配置，SEM 与 ICAP 的仲裁会不会打架？ | `top.v:158-160` | p.101 系统、p.107 |
| Q5 | `trigger()` 注错后等 50 ms 再返回 `isIdle()`。注错成功后 SEM 回到哪个状态？这个返回值能当成功判据吗？ | `sem-device.hpp:110-128` | p.72、p.84 状态机 |
| Q6 | `ENABLE_CLASSIFICATION=false`，但 `status_classification` 仍接进 `bram_ctrl`。它是不是恒 0？软件若等它翻转会永远等不到？ | `sem_ultra_0.xci:12`、`top.v:144` | p.19 特性、p.37 端口 |

---

## 4. 手册页码速查

| 你要查的东西 | PG187 页 |
|---|---|
| 特性、支持/不支持的场景 | 5、19、17 |
| 端口逐条说明 | 37–50 |
| 命令接口与**命令表** | 71–72 |
| 结构选项（core / support / 包装） | 53–55 |
| 系统集成、屏蔽、复位 | 101–107 |
| 定制与生成（GUI 参数含义） | 108–115 |
| 约束（时钟、时序） | 115–120 |
| 示例设计 | 124–135 |
| **注错指导**（先读这个） | 157–159 |
| 设计检查清单 | 160–161 |
| 调试 | 183–190 |

---

## 5. 一句话总结

**这个工程把 SEM 当"可编程的位翻转器"在用**：命令通道给了它地址，状态通道只给了"发生了没有"的二元信息，真正的判据在 DUT 的响应和 `capture_and_run.py` 收集的日志里。理解这一点，你就理解了"IP 使用"和"IP 实现"的分界。
