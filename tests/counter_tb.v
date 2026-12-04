
`timescale 1ns/1ps

module tb_counter_4bit;

reg clk;
reg rst_n;
reg enable;
wire [3:0] count;

// Instantiate DUT
counter_4bit dut (
    .clk    (clk),
    .rst_n  (rst_n),
    .enable (enable),
    .count  (count)
);

// Generate 100 MHz clock
always #5 clk = ~clk;

initial begin
    clk = 0;
    rst_n = 0;
    enable = 0;

    // Apply synchronous reset
    #20;
    rst_n = 1;

    // Enable counter
    #10;
    enable = 1;

    // Count for 20 clock cycles
    #200;

    // Disable counter (hold value)
    enable = 0;
    #50;

    // Enable again
    enable = 1;
    #100;

    // Apply reset again
    rst_n = 0;
    #20;
    rst_n = 1;

    #50;
    $finish;
end

// Display counter values
initial begin
    $monitor("Time=%0t rst_n=%b enable=%b count=%d",
              $time, rst_n, enable, count);
end

endmodule