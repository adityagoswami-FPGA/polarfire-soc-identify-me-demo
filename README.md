# PolarFire SoC Identify ME Debug Demo

A small FPGA signal-capture project demonstrating **Identify ME** instrumentation and acquisition with and without an `enable` rising-transition trigger. The active design is a four-bit Verilog counter targeting **MPFS095T-1FCSG325E**.

The repository preserves the original RTL, demonstration stimulus, pin assignments, Identify probe definition, and the final saved no-trigger capture. Generated vendor/debug implementation, programming databases, machine-specific sessions, and raw device-identifying logs are excluded.

## Design

```mermaid
flowchart LR
    CLK[External clock] --> C[4-bit counter]
    R[Synchronous active-low reset] --> C
    E[Enable] --> C
    C --> O[count 3:0]
    CLK --> I[IICE positive-edge sampler]
    R --> I
    E --> I
    O --> I
    I --> J[Built-in JTAG / FlashPro5]
    J --> D[Identify ME Debugger]
    D --> V[VCD export and waveform review]
```

- `count` resets to zero on a rising clock edge when `rst_n=0`.
- With reset inactive and `enable=1`, it increments modulo 16.
- With reset inactive and `enable=0`, it holds its previous value.
- Reset is **synchronous**, not asynchronous. There are no input synchronizers, debouncers, or clock dividers in this active RTL.
- The old project also contained an unused `counter_sd`/PF_CCC path. That is not the active design and is deliberately not reproduced here.

The original 15-line layout of [`hdl/Counter_4bit.v`](hdl/Counter_4bit.v) is retained because the Identify definition contains source-line breakpoints. Reformatting that file requires reviewing or regenerating those references.

## Target and Pins

| Item | Recorded configuration |
| --- | --- |
| Family / die | PolarFire SoC / MPFS095T |
| Package / speed / range | FCSG325 / -1 / extended |
| Core voltage | 1.0 V |
| Libero SoC | 2025.1.0.14 |
| Synplify Pro / Identify | V-2023.09M-5 |
| Optional RTL simulator | QuestaSim Pro Microchip Edition 2024.3 |
| Debug interface | Built-in JTAG through FlashPro5 |

The board model and physical clock source/frequency are not independently identified by the project files. Check the actual board schematic and wiring before using these assignments.

| Port | Package pin | I/O standard |
| --- | --- | --- |
| `clk` | R18 | LVCMOS18 |
| `rst_n` | Y16 | LVCMOS18 |
| `enable` | U17 | LVCMOS18 |
| `count[0]` | T18 | LVCMOS18 |
| `count[1]` | V17 | LVCMOS18 |
| `count[2]` | U20 | LVCMOS18 |
| `count[3]` | U21 | LVCMOS18 |

These seven user I/Os were reported in Bank 0. The exact constraints are retained in [`constraints/user.pdc`](constraints/user.pdc).

## Identify Configuration

[`debug/identify.idc`](debug/identify.idc) is editable instrumentation configuration, not generated IP implementation.

| Setting | Value |
| --- | --- |
| Communication | Built-in JTAG |
| IICE | `IICE`, regular sampler, controller `none` |
| Sample depth | 128 |
| Sampling clock | `/clk`, positive edge |
| Sample-only signals | `/count`, `/rst_n` |
| Sample-and-trigger signal | `/enable` |
| Source-line breakpoints | Three, covering reset and conditional increment |

The retained instrumentation report described a nine-bit buffer, including breakpoint information beyond the six user-data bits. Trigger position was middle, sampling mode normal, and group 0 selected.

A runtime condition on the existing trigger-capable `enable` signal can be changed in the Debugger. Making a sample-only signal such as `count` trigger-capable requires changing the instrumentation and rebuilding/reprogramming the matching design.

## Recreate the Project

Install the matching Libero SoC, Synplify Pro, Identify ME, and programmer drivers under their own licensing terms. The active counter requires no PF_CCC IP download; device libraries and debug implementation are generated locally.

From the repository root, with `libero.exe` on PATH:

```powershell
& libero.exe "SCRIPT:libero/create_project.tcl" "LOGFILE:create_project.log" | Out-Default
```

Use the full installed executable path if it is not on PATH. This creates `build/libero/counter_demo.prjx`, imports the unchanged RTL/stimulus/PDC, sets `counter_4bit` as root, and requests an Identify implementation named `identify`. It refuses to overwrite an existing build tree and does not program hardware.

1. Open the generated Libero project and open **Synthesize / Synplify Pro** interactively. Libero requires interactive instrumentation setup.
2. Open Identify Instrumentor for the `identify` implementation and import the saved `debug/identify.idc` definition. Alternatively, the provided `debug/configure_identify.tcl`, run explicitly in Synplify Pro's Tcl console, registers the definition in this repository's generated synthesis project.
3. Review the selected clock, sample depth, signals, and source-line breakpoints. Generate the instrumentation, then synthesize and implement the instrumented design.
4. Confirm **MPFS095T / FCSG325**, the pin assignments, and the actual board clock. Supply appropriate timing constraints and inspect setup/hold reports before making timing-closure claims.
5. Explicitly program the matching instrumented image and open Identify Debugger with its matching debug database. Select the actual programmer/cable locally; no cable serial number or private session file is shipped.

Project creation has been exercised with Libero 2025.1.0.14. The interactive instrumentation, full rebuild, and board programming were not rerun during repository preparation. Do not substitute an uninstrumented image or a debug database from a different build.

## Capture Modes

The following files are **explicit hardware-acquisition scripts** for the connected Identify Debugger. They are not run by the project-creation or simulation steps.

### Without a Custom Trigger

Use [`debug/capture_no_trigger.adc`](debug/capture_no_trigger.adc). It disables the demo's `enable` watch, selects middle/normal/group-0 sampling, runs `IICE`, and exports a uniquely named VCD under ignored `build/captures/`.

Disable any additional runtime conditions or breakpoint triggers you introduced separately. The counter can be running normally while the acquisition completes.

### Enable Rising-Transition Trigger

Use [`debug/capture_enable_rise.adc`](debug/capture_enable_rise.adc). The retained debugger command is:

```tcl
watch enable -language verilog {enable} {1'b0} {1'b1}
run -iice {IICE}
```

Arm the acquisition, then drive `enable` from 0 to 1 on the actual hardware. A signal that remains high cannot satisfy a new rising-transition condition. The script exports to a unique filename so later runs do not overwrite earlier evidence.

## Recorded Results

The original debugger session records successful device communication, an automatic no-trigger capture, an `enable` 0-to-1 triggered capture, and a final automatic capture. Raw logs are excluded because they contain host/programmer/device identifiers.

**Only the final no-trigger VCD survives.** The original session overwrote the same export filename after disabling the trigger. [`captures/no-trigger/IICE.vcd`](captures/no-trigger/IICE.vcd), dated November 15, 2026, contains 128 samples: `rst_n=1`, `enable=1`, and modulo-16 counting. It must not be presented as the preserved enable-transition capture.

![Actual saved no-trigger capture plotted by sample index](captures/no-trigger/waveform.svg)

This SVG is a plot derived from the saved VCD, **not an Identify GUI screenshot**. Its horizontal axis is sample index. The VCD's 20 ns spacing comes from a debugger display preference and is not a measured physical clock period. No screenshots were fabricated.

To check the data and regenerate the plot with Node.js:

```text
node scripts/render_capture.cjs
```

The original instrumented build reported 304 LUTs, 375 DFFs, and 455 logic elements, and its programming log recorded success. Its place-and-route run had **no associated timing constraints** and was non-timing-driven. Neither those reports nor synthesis estimates establish post-route timing closure or a validated 100 MHz hardware clock.

## Software Validation

The original [`tests/counter_tb.v`](tests/counter_tb.v) remains demonstration stimulus with printed traces, not a self-checking test.

The additional [`tests/counter_selfcheck.sv`](tests/counter_selfcheck.sv) checks synchronous reset, reset priority, enabled counting, wraparound, disabled hold, and reset assertion between clock edges. Run from `tests/` with the bundled simulator on PATH:

```text
vsim -c -do run.do
```

Preparation results on December 4, 2026: **55 checks passed**, Libero project creation passed, and the saved VCD passed its **128-sample** sequence check. These software checks are separate from the recorded on-chip captures. No new board programming or hardware acquisition was performed.

## Files and Reference

`hdl/` and `constraints/` contain the original user inputs; `debug/` contains instrumentation and explicit acquisition scripts; `libero/` contains project creation; `tests/` contains original and self-checking stimulus; `captures/no-trigger/` contains the reviewed saved evidence. Generated implementation and programming files stay in ignored `build/`.

Related Microchip article: [How to Use Identify ME Debugger to Capture FPGA Signals With and Without Custom Triggers in Libero SoC](https://support.microchip.com/s/article/How-to-Use-Identify-ME-Debugger-to-Capture-FPGA-Signals-With-and-Without-Custom-Triggers-in-Libero-SoC).

The procedures here describe this project's saved configuration and debugger commands, not every attachment or example in the linked article. No open-source license has been assigned. Vendor tools and generated IP are not redistributed; this personal demo is not an official vendor endorsement.

## Figures from the Published Article

The following original technical screenshots are cropped from the published article PDF supplied for this repository. Cropping removes the Salesforce print-page chrome and local workstation-path bars. The screenshots are not new test runs.

**Identify Instrumentor signal role selection:**

![Original Identify Instrumentor menu for selecting Sample Clock, Sample Only, or Sample and Trigger](figures/identify-sample-signal-menu.jpg)

**Choose a custom trigger on the enabled `enable` probe:**

![Original Identify Debugger Watchpoints menu showing Custom trigger](figures/identify-custom-trigger-menu.jpg)

![Original Identify Debugger trigger dialog with Edge Sensitive selected and values 1'b0 to 1'b1](figures/identify-enable-trigger-dialog.jpg)

**Waveform shown after the article's enable-edge trigger procedure:**

![Original waveform viewer screenshot associated with the custom-trigger procedure in the article](figures/identify-enable-trigger-waveform.jpg)

This last image is the article's waveform screenshot, not a bundled VCD from the custom-trigger run. The separately checked-in `captures/no-trigger/IICE.vcd` is the surviving **no-trigger** acquisition. See [`figures/README.md`](figures/README.md) for the source and evidence boundary.
