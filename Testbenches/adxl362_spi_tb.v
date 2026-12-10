`timescale 1ns / 1ps

// Implements a simulated ADXL362 SPI slave, rather than arbitrarily toggling spi_miso
// Allows to test actual communication between FPGA and accelerometer

module adxl362_spi_tb;

    // Inputs
    reg clk;
    reg reset;
    reg spi_miso;

    // Outputs
    wire spi_mosi;
    wire spi_sclk;
    wire spi_cs_n;

    wire signed [15:0] x_data;
    wire signed [15:0] y_data;
    wire signed [15:0] z_data;

    wire data_valid;
    wire sensor_error;

    // Simulated ADXL362 registers
    reg [7:0] sensor_regs [0:255];

    // SPI slave variables
    reg [7:0] received_byte;
    reg [7:0] spi_command;
    reg [7:0] spi_address;
    reg [7:0] response_byte;

    integer bit_count;
    integer byte_count;
    integer i;

    // Instantiate the Unit Under Test (UUT)
    // Shortened delays for simulation
    adxl362_spi #(
        .STARTUP_CYCLES(10),
        .RESET_CYCLES(10),
        .SETTLE_CYCLES(20),
        .POLL_CYCLES(100)
    ) uut (
        .clk(clk),
        .reset(reset),
        .spi_miso(spi_miso),
        .spi_mosi(spi_mosi),
        .spi_sclk(spi_sclk),
        .spi_cs_n(spi_cs_n),
        .x_data(x_data),
        .y_data(y_data),
        .z_data(z_data),
        .data_valid(data_valid),
        .sensor_error(sensor_error)
    );

    // Generate 100 MHz clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Start SPI transaction
    always @(negedge spi_cs_n) begin

        bit_count = 0;
        byte_count = 0;
        received_byte = 0;
        spi_command = 0;
        spi_address = 0;
        response_byte = 0;
        spi_miso = 0;

    end

    // Receive MOSI on rising edge of SPI clock
    always @(posedge spi_sclk) begin

        if (!spi_cs_n) begin

            received_byte = {
                received_byte[6:0], spi_mosi
            };

            bit_count = bit_count + 1;

            if (bit_count == 8) begin

                case (byte_count)

                    0: spi_command = received_byte;

                    1: spi_address = received_byte;

                    default: begin

                        if (spi_command == 8'h0A) begin

                            sensor_regs[spi_address] =
                                received_byte;

                            spi_address = spi_address + 1;

                        end else if (spi_command == 8'h0B) begin

                            spi_address = spi_address + 1;

                        end

                    end

                endcase

                byte_count = byte_count + 1;
                bit_count = 0;
                received_byte = 0;

            end
        end
    end

    // Send MISO on falling edge of SPI clock
    always @(negedge spi_sclk) begin

        if (!spi_cs_n) begin

            if ((spi_command == 8'h0B) &&
                (byte_count >= 2)) begin

                response_byte = sensor_regs[spi_address];

                spi_miso = response_byte[7 - bit_count];

            end else begin

                spi_miso = 0;

            end
        end
    end

    // End SPI transaction
    always @(posedge spi_cs_n) begin

        spi_miso = 0;

    end

    // Task to set simulated X, Y, Z acceleration
    task set_xyz;

        input signed [15:0] x;
        input signed [15:0] y;
        input signed [15:0] z;

        begin

            sensor_regs[8'h0E] = x[7:0];
            sensor_regs[8'h0F] = x[15:8];

            sensor_regs[8'h10] = y[7:0];
            sensor_regs[8'h11] = y[15:8];

            sensor_regs[8'h12] = z[7:0];
            sensor_regs[8'h13] = z[15:8];

        end

    endtask

    // Test stimulus
    initial begin

        // Initialize inputs
        reset = 1;
        spi_miso = 0;

        bit_count = 0;
        byte_count = 0;
        received_byte = 0;
        spi_command = 0;
        spi_address = 0;
        response_byte = 0;

        // Initialize simulated sensor registers
        for (i = 0; i < 256; i = i + 1)
            sensor_regs[i] = 8'h00;

        // Correct ADXL362 part ID
        sensor_regs[8'h02] = 8'hF2;

        // Data ready, no sensor error
        sensor_regs[8'h0B] = 8'h01;

        // ------------------------------------------
        // Test 1: Level orientation
        // X = 0, Y = 0, Z = 1000
        // ------------------------------------------

        set_xyz(16'sd0, 16'sd0, 16'sd1000);

        #100;
        reset = 0;

        @(posedge data_valid);
        @(negedge clk);

        // ------------------------------------------
        // Test 2: Positive X tilt
        // X = 500, Y = 0, Z = 866
        // ------------------------------------------

        set_xyz(16'sd500, 16'sd0, 16'sd866);

        @(posedge data_valid);
        @(negedge clk);

        // ------------------------------------------
        // Test 3: Negative X tilt
        // X = -500, Y = 0, Z = 866
        // ------------------------------------------

        set_xyz(-16'sd500, 16'sd0, 16'sd866);

        @(posedge data_valid);
        @(negedge clk);

        // ------------------------------------------
        // Test 4: Positive Y tilt
        // X = 0, Y = 500, Z = 866
        // ------------------------------------------

        set_xyz(16'sd0, 16'sd500, 16'sd866);

        @(posedge data_valid);
        @(negedge clk);

        // ------------------------------------------
        // Test 5: Negative Y tilt
        // X = 0, Y = -500, Z = 866
        // ------------------------------------------

        set_xyz(16'sd0, -16'sd500, 16'sd866);

        @(posedge data_valid);
        @(negedge clk);

        // ------------------------------------------
        // Test 6: Combined X and Y tilt
        // X = 300, Y = -400, Z = 866
        // ------------------------------------------

        set_xyz(16'sd300, -16'sd400, 16'sd866);

        @(posedge data_valid);
        @(negedge clk);

        // ------------------------------------------
        // Test 7: Upside-down orientation
        // X = 0, Y = 0, Z = -1000
        // ------------------------------------------

        set_xyz(16'sd0, 16'sd0, -16'sd1000);

        @(posedge data_valid);
        @(negedge clk);

        // ------------------------------------------
        // Test 8: Data not ready
        // ------------------------------------------

        sensor_regs[8'h0B] = 8'h00;

        #50000;

        // ------------------------------------------
        // Test 9: Data becomes ready again
        // ------------------------------------------

        set_xyz(16'sd0, 16'sd0, 16'sd1000);

        sensor_regs[8'h0B] = 8'h01;

        @(posedge data_valid);
        @(negedge clk);

        // ------------------------------------------
        // Test 10: Sensor error
        // ------------------------------------------

        sensor_regs[8'h0B] = 8'h80;

        #50000;

        // ------------------------------------------
        // Test 11: Reset and recovery
        // ------------------------------------------

        sensor_regs[8'h0B] = 8'h01;

        reset = 1;
        #100;
        reset = 0;

        @(posedge data_valid);

        #10000;

        $finish;

    end

    // Simulation timeout
    initial begin
        #2000000;
        $finish;
    end

endmodule