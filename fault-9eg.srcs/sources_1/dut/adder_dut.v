`timescale 1 ps / 1 ps
(* DONT_TOUCH = "TRUE" *)
module adder_dut (

    input wire rst_n,
    input wire clk,

    input wire [31:0] param1,
    input wire [31:0] param2,

    output wire [31:0] result
);

    reg [31:0] result_reg;

    assign result = result_reg;


    always @(posedge clk or negedge rst_n) begin

        if (rst_n == 0) begin
            result_reg <= 0;
        end else begin
            result_reg <= param1 + param2;
        end

    end


endmodule
