`timescale 1 ps / 1 ps

module fim (
    input wire clk,
    input wire rst_n,

    // 时钟周期设定
    input wire [31:0] cycle_to_finish,
    input wire [31:0] cycle_to_inject,

    // 标志�?
    input wire dut_clk_en,

    // 给上层PS的反�?
    output wire [31:0] current_cycle,
    output wire        initialized,
    output wire        finish,

    // 给SEM的信�?
    output wire inject_pulse,

    // 给待测算法的时钟信号
    output wire dut_clk

);

    wire inject_en = (current_cycle_reg >= cycle_to_inject) && dut_clk_en;
    wire internal_clk_ce = dut_clk_en && (!finish);

    reg [31:0] current_cycle_reg;
    reg        inject_en_d1;

    assign current_cycle = current_cycle_reg;
    assign inject_pulse  = inject_en && (~inject_en_d1);
    assign initialized   = (current_cycle_reg == 0);
    assign finish        = (cycle_to_finish != 32'b0) && (current_cycle_reg >= cycle_to_finish);


    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            inject_en_d1 <= 0;
        end else begin
            inject_en_d1 <= inject_en;
        end

    end

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            current_cycle_reg <= 0;
        end else if (dut_clk_en) begin

            if (current_cycle_reg < cycle_to_finish) begin
                current_cycle_reg <= current_cycle_reg + 1;
            end

        end

    end

    BUFGCE dut_clk_generator (
        .I (clk),
        .CE(internal_clk_ce),
        .O (dut_clk)
    );



endmodule
