`timescale 1ns/1ps

module mac8_tb;
    reg         clk = 0;
    reg         reset = 0, enable = 0;
    reg  [7:0]  A = 0, B = 0;
    wire [19:0] Y;

    reg  [19:0] exp;                       // running sum of accepted products
    reg  [19:0] exp_prev;                  // sum before this cycle's product
    reg  [19:0] exp_y;                     // value Y must show after this edge
    integer     errors = 0, tests = 0;
    integer     sec_tests, sec_errors;
    integer     i, seed = 1;
    reg  [7:0]  ra, rb;
    reg         rr, re;

    mac8 dut (.clk(clk), .reset(reset), .enable(enable), .A(A), .B(B), .Y(Y));

    always #2 clk = ~clk;                  // 4 ns period

    // One clock cycle: drive inputs at negedge, check Y just after posedge.
    // The DUT has a latency of one cycle: the product of cycle k reaches Y
    // after the edge of cycle k+1. A reset in cycle k clears acc and also
    // drops the product that was still pending from cycle k-1.
    task step(input r, input e, input [7:0] a, input [7:0] b);
        begin
            @(negedge clk);
            reset = r; enable = e; A = a; B = b;
            @(posedge clk);
            exp_prev = exp;
            if (r)      exp = 20'd0;
            else if (e) exp = exp + a * b;
            exp_y = r ? 20'd0 : exp_prev;
            #1;
            tests = tests + 1; sec_tests = sec_tests + 1;
            if (Y !== exp_y) begin
                errors = errors + 1; sec_errors = sec_errors + 1;
                $display("FAIL t=%0t rst=%b en=%b A=%0d B=%0d : Y=%0d expected=%0d",
                         $time, r, e, a, b, Y, exp_y);
            end
        end
    endtask

    task start_section(input [511:0] name);
        begin
            sec_tests = 0; sec_errors = 0;
            $display("--- %0s ---", name);
        end
    endtask

    task end_section;
        begin
            $display("    %0d checks, %0d errors", sec_tests, sec_errors);
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, mac8_tb);
        exp = 0; exp_prev = 0;

        start_section("a) Reset operation");
        step(1, 0, 8'd0,  8'd0);
        step(1, 1, 8'd7,  8'd9);
        step(0, 1, 8'd5,  8'd5);
        step(1, 1, 8'd5,  8'd5);
        end_section;

        start_section("b) Accumulation, enable = 1");
        step(0, 1, 8'd3,  8'd4);
        step(0, 1, 8'd10, 8'd20);
        step(0, 1, 8'd1,  8'd1);
        step(0, 1, 8'd100, 8'd100);
        end_section;

        start_section("c) Hold, enable = 0");
        step(0, 0, 8'd50,  8'd50);
        step(0, 0, 8'd255, 8'd255);
        step(0, 0, 8'd1,   8'd2);
        end_section;

        start_section("d) Different A and B combinations");
        step(1, 0, 8'd0, 8'd0);
        step(0, 1, 8'd2,   8'd3);
        step(0, 1, 8'd17,  8'd29);
        step(0, 1, 8'd128, 8'd2);
        step(0, 1, 8'd99,  8'd201);
        step(0, 1, 8'd15,  8'd15);
        end_section;

        start_section("e) Boundary cases (0 and 255)");
        step(1, 0, 8'd0, 8'd0);
        step(0, 1, 8'd0,   8'd0);
        step(0, 1, 8'd0,   8'd255);
        step(0, 1, 8'd255, 8'd0);
        step(0, 1, 8'd255, 8'd255);
        step(0, 1, 8'd1,   8'd255);
        step(0, 1, 8'd255, 8'd1);
        end_section;

        start_section("f) One-cycle latency");
        step(1, 0, 8'd0, 8'd0);
        step(0, 1, 8'd3, 8'd4);     // Y still 0
        step(0, 0, 8'd0, 8'd0);     // Y = 12
        step(0, 0, 8'd0, 8'd0);     // Y stays 12
        end_section;

        start_section("g) Operand isolation: A and B toggle with enable = 0");
        step(1, 0, 8'd0, 8'd0);
        step(0, 1, 8'd200, 8'd150);
        step(0, 1, 8'd33,  8'd77);
        for (i = 0; i < 20; i = i + 1) begin
            ra = $random(seed);
            rb = $random(seed);
            step(0, 0, ra, rb);     // Y must settle and stay constant
        end
        end_section;

        start_section("h) Reset drops the pending product");
        step(1, 0, 8'd0, 8'd0);
        step(0, 1, 8'd9, 8'd9);
        step(1, 1, 8'd9, 8'd9);     // reset while a product is pending
        step(0, 0, 8'd0, 8'd0);     // Y must be 0, not 81
        step(0, 0, 8'd0, 8'd0);
        step(0, 1, 8'd2, 8'd2);     // normal operation resumes
        step(0, 0, 8'd0, 8'd0);     // Y = 4
        end_section;

        start_section("i) 2000 random test cases");
        step(1, 0, 8'd0, 8'd0);
        for (i = 0; i < 2000; i = i + 1) begin
            ra = $random(seed);
            rb = $random(seed);
            re = (($random(seed) & 3) != 0);
            rr = (($random(seed) & 63) == 0);
            step(rr, re, ra, rb);
        end
        end_section;

        $display("=========================================");
        $display("Total checks: %0d   Total errors: %0d", tests, errors);
        if (errors == 0) $display("RESULT: PASS");
        else             $display("RESULT: FAIL");
        $display("=========================================");
        $finish;
    end
endmodule
