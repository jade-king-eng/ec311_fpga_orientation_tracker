a. FPGA Orientation Tracker with VGA Artificial Horizon

**EC311 Final Project, Boston University**

b. Team Members

- Jade King
- Jason Xu
- Mairead Peel
- Aishat Balogun

c. Demo Video

(https://drive.google.com/file/d/1w74OmPsYloy2Ijk0lNPsB4b_BwbbQmuT/view?usp=vids_web)

d. Overview

This project turns a Nexys 4 DDR board into a digital tilt sensor and artificial horizon. The board's on-board ADXL362 accelerometer measures the direction of gravity. The FPGA reads it over SPI, computes **pitch** and **roll** in whole degrees, and shows them two ways:

- **7-segment display:** numeric pitch (left four digits) and roll (right four digits).
- **VGA monitor:** an artificial horizon (sky above, ground below, horizon line) that shifts and rotates as the board tilts.

The center button zeroes the angles, so any surface can be used as the reference "level."

**Example uses:** a backup attitude indicator for a small aircraft, a ground display for a drone or RC plane, or a digital level for leveling a camera mount.

### Specifications

- 100 MHz system clock (10 ns period), with timing constraints met
- ADXL362 over SPI mode 0, 2 MHz, MSB first
- Pitch range -90 to +90 degrees, roll range -180 to +180 degrees, whole-degree resolution
- VGA output with 4 bits per color channel

### Limitation

The design uses gravity only, so it is accurate when the board is held steady. Real aircraft instruments also use gyroscopes to handle acceleration.

e. How to Run the Project

This is the process our team followed.

### 1. Get the code

Clone the repository. The final design is on the `main` branch.

```
git clone https://github.com/jade-king-eng/ec311_fpga_orientation_tracker.git
cd ec311_fpga_orientation_tracker
```

### 2. Create the Vivado project

1. Open Vivado and create a new RTL project for the Nexys board's Artix-7 part (XC7A100T).
2. Choose **Add Sources**, then **Add or create design sources**. Turn **off** "Copy sources into project" so Vivado uses the files in the repo.
3. Add these files from `Verilog/`:
   - `adxl362_spi.v` and `orientation_processing.v`
   - everything in `Verilog/top/` (`top.v`, `Seven_Segment.v`, `bin_to_bcd.v`, `display_mux.v`, `seven_segment_decoder.v`, `Debouncer.v`, `edge_detector.v`)
   - the four VGA files from `Verilog/vga/`: `vga_horizon.v`, `vga_timing.v`, `horizon_renderer.v`, `trig_lut.v`
4. Choose **Add or create constraints** and add `Constraints/constraints.xdc` as a constraint file (not a design source). It holds the pin map and the 100 MHz clock definition.
5. In the Sources window, confirm that `top` is the top module and the hierarchy shows no question marks.

### 3. Simulate first 

1. Add the files from `Testbenches/` as simulation sources. 
2. Set `top_tb` (in `Testbenches/top/`) as the simulation top and launch the behavioral simulation.
3. In the Scope panel, expand `top_tb`, then `uut`, and add `pitch`, `roll`, `data_valid`, `zero_pulse` and `led` to the waveform (also `p_digits` and `r_digits` under `u_seven`).
4. Click **Run All once** and let it finish at about 1.1 ms. Do not click Run All again, because the clock keeps running and the waveform becomes unusable. Use Restart before rerunning.
5. Check that pitch and roll step through the seven test phases: level, pitch +30, zero, back to level (reads -30), zero, roll +45, and pitch 90.

### 4. Synthesize, implement and check timing

1. Click **Run Synthesis**, then **Run Implementation**.
2. Open the implemented design and run **Report Timing Summary**.
3. WNS (worst negative slack) must be positive. After Jason's rewrite of the angle math, ours was +0.709 ns with 0 failing endpoints.
4. If you change any design file, reset the runs and rerun implementation. Do not use Force Up-to-Date.

### 5. Generate the bitstream and program the board

1. Click **Generate Bitstream**. If it fails with NSTD-1 or UCIO-1 errors, the XDC was not added as a constraints file.
2. Plug in and power on the board. Open **Hardware Manager**, choose **Open Target**, then **Auto Connect**, then **Program Device** and select the generated `.bit` file.
3. Connect the VGA monitor.

### 6. Test on the board

1. The design resets itself at startup. Allow about 60 to 70 ms for the accelerometer startup sequence.
2. Check the LEDs: `LED[0]` (sensor error) should stay off, and `LED[2]` should glow as new samples arrive.
3. Lay the board flat and press **BTNC**. The display should read 0 for pitch and roll.
4. Tilt the board. The 7-segment digits and the VGA horizon should follow, with pitch on the left four digits and roll on the right four.
5. Press **BTNC** while tilted to zero the angles again.
6. Press **BTND** if the display or horizon ever gets stuck.

### Board controls

| Control | Function |
|---|---|
| BTNC (center button) | Zero pitch and roll |
| BTND (down button) | Reset the whole design |
| LED[0] | Sensor error flag |
| LED[1] | Lit while BTNC is held |
| LED[2] | Toggles on every new sensor sample |

f. Code Structure

```
top
|-- debouncer              (db_zero)    cleans up the BTNC press (Debouncer.v)
|-- edge_detector          (ed_zero)    one-clock zero_pulse on the press
|-- adxl362_spi            (u_spi)      reads X/Y/Z from the sensor over SPI
|-- orientation_processing (u_orient)   X/Y/Z to pitch and roll, with zero reference
|-- Seven_Segment          (u_seven)    angles to display digits
|   |-- bin_to_bcd (x2)                 binary angle to decimal digits and sign
|   `-- display_mux                     scans the 8 digits
|       `-- seven_segment_decoder       4-bit code to segment pattern
`-- vga_horizon            (u_horizon)  artificial horizon video
    |-- vga_timing                      pixel counters and sync pulses
    |-- horizon_renderer                per-pixel sky/ground/line decision
    `-- trig_lut                        sine/cosine lookup for rotation
```

g. Design Notes

- **Timing closure.** The first version of the angle math did a divide and square root in a single clock cycle. It passed simulation but failed timing at 100 MHz (WNS about -125 ns, a 135 ns path with 291 logic levels). Jason restructured the math into a multi-cycle state machine that computes one bit per clock. After the change, timing was met (WNS +0.709 ns, 0 failing endpoints).
- **Why a display multiplexer.** The board's eight 7-segment digits share one set of segment wires, so the design lights one digit at a time fast enough to look continuous.
- **Zero reference.** Zeroing stores the current angles and subtracts them from later readings.

YouTube Demo Video Information
Video Title: FPGA-Based Aircraft Attitude Indicator | Nexys A7 Orientation Tracker | BU EC311 Final Project

Team Name: The Orientation Station

Team Members: Jade King, Aishat Balogun, Mairead Peel, Jason Xu

YouTube Description:

The FPGA Orientation Tracker is an FPGA-based aircraft attitude indicator developed for Boston University's EC311 Introduction to Digital Logic Design course. Using the Nexys A7's onboard ADXL362 accelerometer and a custom SPI controller implemented in Verilog, the system filters acceleration measurements, estimates pitch and roll in real time, and displays the results on both a VGA artificial horizon and the onboard seven-segment display. A pushbutton allows the user to establish a new zero-reference orientation, with all processing and display generation performed entirely in FPGA hardware.

GitHub Repository: https://github.com/jade-king-eng/ec311_fpga_orientation_tracker

Team: The Orientation Station

Team Members: Jade King, Aishat Balogun, Mairead Peel, Jason Xu