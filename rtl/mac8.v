module mac8 (
    input         clk,
    input         reset,  
    input         enable,
    input  [7:0]  A,
    input  [7:0]  B,
    output [19:0] Y
);

    reg  [19:0] acc;
    wire [15:0] product = A * B; 

    always @(posedge clk) begin
        if (reset)
            acc <= 20'd0;
        else if (enable)
            acc <= acc + product;
    end

    assign Y = acc;

endmodule
