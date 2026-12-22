`timescale 1ns/1ps
module mac8_tb;
    reg         clk = 0;
    reg         reset = 0, enable = 0;
    reg  [7:0]  A = 0, B = 0;
    wire [19:0] Y;

    reg  [15:0] m1, m2;                    
    reg         mv1, mv2;                  
    reg  [19:0] macc;                     

    integer     errors = 0, tests = 0;
    integer     sec_tests, sec_errors;
    integer     i, seed = 1;
    reg  [7:0]  ra, rb;
    reg         rr, re;

    mac8 dut (.clk(clk), .reset(reset), .enable(enable), .A(A), .B(B), .Y(Y));

    always #2 clk = ~clk;                 

    task step(input r, input e, input [7:0] a, input [7:0] b);
        begin
            @(negedge clk);
            reset = r; enable = e; A = a; B = b;
            @(posedge clk);
            // update the model in the same order the hardware registers update
            if (r) begin
                macc = 20'd0; mv1 = 1'b0; mv2 = 1'b0;
            end else begin
                if (mv2) macc = macc + m2;
                m2  = m1;      mv2 = mv1;
                m1  = a * b;   mv1 = e;
            end
            #1;
            tests = tests + 1; sec_tests = sec_tests + 1;
            if (Y !== macc) begin
                errors = errors + 1; sec_errors = sec_errors + 1;
                $display("FAIL t=%0t rst=%b en=%b A=%0d B=%0d : Y=%0d expected=%0d",
                         $time, r, e, a, b, Y, macc);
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
        macc = 0; m1 = 0; m2 = 0; mv1 = 0; mv2 = 0;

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

        start_section("f) 2000 random test cases");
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
