`timescale 1ns/1ps

module mac8_tb;

reg         clk = 0;

reg         reset = 0, enable = 0;

reg  [7:0]  A = 0, B = 0;

wire [19:0] Y;
reg  [19:0] exp;                      
integer     errors = 0, tests = 0;
integer     sec_tests, sec_errors;
integer     i, seed = 1;
reg  [7:0]  ra, rb;
reg         rr, re;

// Track start time of current section and simulation start time
time        sec_start_time;
time        sim_start_time;

mac8 dut (.clk(clk), .reset(reset), .enable(enable), .A(A), .B(B), .Y(Y));

always #2 clk = ~clk;                  // time period: 4ns

// task to update expected value of accumulator and to compare the actual and expected value of the accumulator
task step(input r, input e, input [7:0] a, input [7:0] b);
    begin
        @(negedge clk);
        reset = r; enable = e; A = a; B = b;
        @(posedge clk);
        if (r)      exp = 20'd0;
        else if (e) exp = exp + a * b;
        #1; // waiting for 1ns since the DUT's output changes just after the clock edge
        tests = tests + 1; sec_tests = sec_tests + 1;
        if (Y !== exp) begin
            errors = errors + 1; sec_errors = sec_errors + 1;
            $display("FAIL t=%0t rst=%b en=%b A=%0d B=%0d : Y=%0d expected=%0d",
                     $time, r, e, a, b, Y, exp);
        end
    end
endtask

task start_section(input [255:0] name);
    begin
        sec_tests = 0; sec_errors = 0;
        sec_start_time = $time;
        $display("--- %0s --- [Start: %0d ns]", name, sec_start_time);
    end
endtask

task end_section;
    begin
        $display("    %0d checks, %0d errors | Time Range: %0d ns to %0d ns (Duration: %0d ns)", 
                 sec_tests, sec_errors, sec_start_time, $time, $time - sec_start_time);
    end
endtask

initial begin
    sim_start_time = $time; // Capture absolute start (0 ns)
    $dumpfile("dump_baseline.vcd"); // all signal changes written to dump.vcd for GTKWave
    $dumpvars(0, mac8_tb); // every signal in mac8_tb is recorded
    exp = 0;

    start_section("a) Reset operation");
    step(1, 0, 8'd0,  8'd0);
    step(1, 1, 8'd7,  8'd9);    // reset has priority over enable
    step(0, 1, 8'd5,  8'd5);
    step(1, 1, 8'd5,  8'd5);    // reset a non-zero value in accumulator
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
        re = (($random(seed) & 3) != 0);        // enable about 75% of the time
        rr = (($random(seed) & 63) == 0);  
        step(rr, re, ra, rb);
    end
    end_section;

    $display("=========================================");
    $display("Total simulation time: 0 ns to %0d ns", $time);
    $display("Total checks: %0d   Total errors: %0d", tests, errors);
    if (errors == 0) $display("RESULT: PASS");
    else             $display("RESULT: FAIL");
    $display("=========================================");
    $finish;
end
endmodule
