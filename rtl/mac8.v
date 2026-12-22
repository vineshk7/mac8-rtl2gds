module mac8 (
    input         clk,
    input         reset,    
    input         enable,
    input  [7:0]  A,
    input  [7:0]  B,
    output [19:0] Y
);

    reg [11:0] pl;         
    reg [11:0] ph;          
    reg        v1;          
    reg [15:0] prod;        
    reg        v2;          
    reg [19:0] acc;         

    always @(posedge clk) begin
        pl   <= A * B[3:0];
        ph   <= A * B[7:4];
        prod <= {4'b0000, pl} + {ph, 4'b0000};

        if (reset) begin
            v1  <= 1'b0;
            v2  <= 1'b0;
            acc <= 20'd0;
        end else begin
            v1 <= enable;
            v2 <= v1;
            if (v2)
                acc <= acc + {4'b0000, prod};
        end
    end

    assign Y = acc;

endmodule
