module mac8 (
    input         clk,
    input         reset,    
    input         enable,
    input  [7:0]  A,
    input  [7:0]  B,
    output [19:0] Y
);

    reg [15:0] prod_r;      
    reg        valid_r;     
    reg [19:0] acc;         

    always @(posedge clk) begin
        prod_r <= A * B;                 

        if (reset) begin
            valid_r <= 1'b0;             
            acc     <= 20'd0;
        end else begin
            valid_r <= enable;
            if (valid_r)
                acc <= acc + prod_r;
        end
    end

    assign Y = acc;

endmodule
