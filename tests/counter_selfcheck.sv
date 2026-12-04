`timescale 1ns/1ps

module counter_selfcheck;
    reg clk = 0;
    reg rst_n = 0;
    reg enable = 1;
    wire [3:0] count;
    reg [3:0] expected = 0;
    integer checks = 0;
    integer index;

    counter_4bit dut(.clk(clk), .rst_n(rst_n), .enable(enable), .count(count));
    always #5 clk = ~clk;

    task check_count;
        begin
            checks = checks+1;
            if (count !== expected)
                $fatal(1,"count=%0d expected=%0d at time %0t",count,expected,$time);
        end
    endtask

    task cycle(input reset_value, input enable_value);
        begin
            @(negedge clk);
            rst_n = reset_value;
            enable = enable_value;
            @(posedge clk);
            if (!reset_value) expected = 0;
            else if (enable_value) expected = expected+1'b1;
            #1;
            check_count();
        end
    endtask

    initial begin
        cycle(0,1);
        cycle(0,1);
        for (index=0; index<40; index=index+1) cycle(1,1);
        repeat (5) cycle(1,0);
        // Reset is synchronous: asserting it between edges must not change count.
        @(negedge clk);
        rst_n = 0;
        enable = 1;
        #1;
        check_count();
        @(posedge clk);
        expected = 0;
        #1;
        check_count();
        repeat (3) cycle(0,1);
        repeat (2) cycle(1,0);
        cycle(1,1);
        $display("COUNTER_SELF_CHECK_PASS: %0d checks",checks);
        $finish;
    end
endmodule
