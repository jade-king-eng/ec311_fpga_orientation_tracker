`timescale 1ns / 1ps

// Nexys A7 ADXL362 controller. All sequential logic uses the 100 MHz clk.
// SPI mode 0, 2 MHz, MSB first. Outputs native sensor axes, not angles.

module adxl362_spi #(
    parameter integer STARTUP_CYCLES = 1000000, // 10 ms
    parameter integer RESET_CYCLES   = 100000,  // 1 ms
    parameter integer SETTLE_CYCLES  = 5000000, // 50 ms
    parameter integer POLL_CYCLES    = 100000   // 1 ms; keep > 80 us
)(
    input  wire clk,
    input  wire reset,
    input  wire spi_miso,

    output reg  spi_mosi,
    output reg  spi_sclk,
    output reg  spi_cs_n,

    output reg signed [15:0] x_data,
    output reg signed [15:0] y_data,
    output reg signed [15:0] z_data,

    output reg  data_valid,
    output reg  sensor_error
);

    localparam integer HALF_PERIOD = 25; // 25 x 10 ns = 250 ns

    // Physical SPI transaction states.
    localparam [2:0] DELAY    = 0,
                     START    = 1,
                     SHIFT    = 2,
                     HOLD     = 3,
                     GAP      = 4,
                     COMPLETE = 5,
                     FAULT    = 6;

    reg [2:0] state;

    // Which command is being performed (high-level FSM).
    localparam [2:0] SOFT_RESET  = 0,
                     READ_ID     = 1,
                     SET_FILTER  = 2,
                     SET_POWER   = 3,
                     READ_STATUS = 4,
                     READ_XYZ    = 5;

    reg [2:0] command;

    reg [63:0] tx_shift, rx_shift;
    reg [6:0] bits_left;
    reg [4:0] spi_count;
    reg [31:0] delay_left;

    // Left-aligned transmit frames; 24 bits for single-register access,
    // 64 bits for the six-byte XYZ burst read.

    reg [63:0] frame;
    reg [6:0] frame_bits;

    always @* begin

        frame_bits = 7'd24;

        case (command)

            SOFT_RESET:
                frame = {8'h0A, 8'h1F, 8'h52, 40'b0};

            READ_ID:
                frame = {8'h0B, 8'h02, 48'b0};

            SET_FILTER:
                frame = {8'h0A, 8'h2C, 8'h03, 40'b0};

            SET_POWER:
                frame = {8'h0A, 8'h2D, 8'h02, 40'b0};

            READ_STATUS:
                frame = {8'h0B, 8'h0B, 48'b0};

            READ_XYZ: begin
                frame = {8'h0B, 8'h0E, 48'b0};
                frame_bits = 7'd64;
            end

            default:
                frame = 64'b0;

        endcase
    end

    always @(posedge clk) begin

        if (reset) begin

            state        <= DELAY;
            command      <= SOFT_RESET;
            delay_left   <= STARTUP_CYCLES;

            spi_count    <= 0;
            bits_left    <= 0;

            tx_shift     <= 0;
            rx_shift     <= 0;

            spi_cs_n     <= 1'b1;
            spi_sclk     <= 1'b0;
            spi_mosi     <= 1'b0;

            x_data       <= 16'sd0;
            y_data       <= 16'sd0;
            z_data       <= 16'sd0;

            data_valid   <= 1'b0;
            sensor_error <= 1'b0;

        end else begin

            // Default: pulse only in READ_XYZ completion.
            data_valid <= 1'b0;

            case (state)

                DELAY: begin

                    if (delay_left <= 1)
                        state <= START;
                    else
                        delay_left <= delay_left - 1'b1;

                end

                START: begin

                    tx_shift  <= frame;
                    rx_shift  <= 0;
                    bits_left <= frame_bits;
                    spi_count <= 0;

                    spi_cs_n  <= 1'b0;
                    spi_sclk  <= 1'b0;

                    // First bit before rising edge.
                    spi_mosi  <= frame[63];

                    state     <= SHIFT;

                end

                SHIFT: begin

                    if (spi_count == HALF_PERIOD-1) begin

                        spi_count <= 0;

                        if (!spi_sclk) begin

                            // Rising SPI edge: capture MISO.
                            spi_sclk <= 1'b1;
                            rx_shift <= {rx_shift[62:0], spi_miso};

                        end else begin

                            // Falling SPI edge: prepare next MOSI bit.
                            spi_sclk <= 1'b0;

                            if (bits_left == 1) begin

                                bits_left <= 0;
                                state <= HOLD;

                            end else begin

                                bits_left <= bits_left - 1'b1;
                                tx_shift <= {tx_shift[62:0], 1'b0};
                                spi_mosi <= tx_shift[62];

                            end
                        end

                    end else begin

                        spi_count <= spi_count + 1'b1;

                    end
                end

                HOLD: begin

                    // Leave CS asserted for 250 ns after final falling edge.
                    if (spi_count == HALF_PERIOD-1) begin

                        spi_count <= 0;
                        spi_cs_n <= 1'b1;
                        spi_mosi <= 1'b0;
                        state <= GAP;

                    end else begin

                        spi_count <= spi_count + 1'b1;

                    end
                end

                GAP: begin

                    // Guarantee at least 250 ns of CS-high between frames.
                    if (spi_count == HALF_PERIOD-1) begin

                        spi_count <= 0;
                        state <= COMPLETE;

                    end else begin

                        spi_count <= spi_count + 1'b1;

                    end
                end

                COMPLETE: begin

                    case (command)

                        SOFT_RESET: begin

                            command <= READ_ID;
                            delay_left <= RESET_CYCLES;
                            state <= DELAY;

                        end

                        READ_ID: begin

                            if (rx_shift[7:0] == 8'hF2) begin

                                command <= SET_FILTER;
                                state <= START;

                            end else begin

                                sensor_error <= 1'b1;
                                state <= FAULT;

                            end
                        end

                        SET_FILTER: begin

                            command <= SET_POWER;
                            state <= START;

                        end

                        SET_POWER: begin

                            command <= READ_STATUS;
                            delay_left <= SETTLE_CYCLES;
                            state <= DELAY;

                        end

                        READ_STATUS: begin

                            // Bit 7 = user register error.
                            // Bit 0 = data ready.

                            if (rx_shift[7]) begin

                                sensor_error <= 1'b1;
                                state <= FAULT;

                            end else if (rx_shift[0]) begin

                                command <= READ_XYZ;
                                state <= START;

                            end else begin

                                delay_left <= POLL_CYCLES;
                                state <= DELAY;

                            end
                        end

                        READ_XYZ: begin

                            // RX[47:0] = XL XH YL YH ZL ZH.
                            // Sensor supplies sign extension in each high byte.

                            x_data <= {rx_shift[39:32], rx_shift[47:40]};
                            y_data <= {rx_shift[23:16], rx_shift[31:24]};
                            z_data <= {rx_shift[7:0],   rx_shift[15:8]};

                            data_valid <= 1'b1;

                            command <= READ_STATUS;
                            delay_left <= POLL_CYCLES;
                            state <= DELAY;

                        end

                        default: begin

                            sensor_error <= 1'b1;
                            state <= FAULT;

                        end

                    endcase
                end

                FAULT: begin

                    // Sticky fault; press reset to reinitialize.
                    spi_cs_n <= 1'b1;
                    spi_sclk <= 1'b0;
                    spi_mosi <= 1'b0;

                end

                default: begin

                    spi_cs_n <= 1'b1;
                    spi_sclk <= 1'b0;
                    spi_mosi <= 1'b0;

                    sensor_error <= 1'b1;
                    state <= FAULT;

                end

            endcase
        end
    end

endmodule