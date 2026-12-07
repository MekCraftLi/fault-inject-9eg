`timescale 1 ns / 1 ps

module tb_rrc_dut;

    reg clk;
    reg rst;
    reg algo_rst_n;
    reg algo_clk_en;

    reg [7:0] sample_len;
    reg [7:0] flush_len;
    reg [7:0] sym_offset;
    reg [7:0] sym_step;
    reg [7:0] num_syms;

    reg [31:0] stim_mem [0:127];

    wire [6:0] dut_stim_idx;
    wire [6:0] gld_stim_idx;
    wire [31:0] dut_stim_iq = stim_mem[dut_stim_idx];
    wire [31:0] gld_stim_iq = stim_mem[gld_stim_idx];

    wire dut_clk, dut_fin;
    wire gld_clk, gld_fin;
    reg  [31:0] exec_cycles;

    fim u_fim_dut (
        .clk            (clk),
        .rst_n          (algo_rst_n),
        .cycle_to_finish(exec_cycles),
        .cycle_to_inject(32'hFFFF_FFFF),
        .dut_clk_en     (algo_clk_en),
        .current_cycle  (),
        .initialized    (),
        .finish         (dut_fin),
        .inject_pulse   (),
        .dut_clk        (dut_clk)
    );

    fim u_fim_gld (
        .clk            (clk),
        .rst_n          (algo_rst_n),
        .cycle_to_finish(exec_cycles),
        .cycle_to_inject(32'hFFFF_FFFF),
        .dut_clk_en     (algo_clk_en),
        .current_cycle  (),
        .initialized    (),
        .finish         (gld_fin),
        .inject_pulse   (),
        .dut_clk        (gld_clk)
    );

    wire dut_sync_rst, dut_valid_in, dut_valid_out;
    wire signed [15:0] dut_data_in_i, dut_data_in_q;
    wire signed [31:0] dut_data_out_i, dut_data_out_q;

    wire gld_sync_rst, gld_valid_in, gld_valid_out;
    wire signed [15:0] gld_data_in_i, gld_data_in_q;
    wire signed [31:0] gld_data_out_i, gld_data_out_q;

    reg inject_q_err;
    wire signed [31:0] dut_data_out_q_mux = inject_q_err ? (dut_data_out_q ^ 32'h8000_0000) : dut_data_out_q;

    rrc_iq_dsp u_dut (
        .clk       (dut_clk),
        .reset     (~algo_rst_n),
        .clk_enable(1'b1),
        .syncReset (dut_sync_rst),
        .validIn   (dut_valid_in),
        .dataIn_i  (dut_data_in_i),
        .dataIn_q  (dut_data_in_q),
        .validOut  (dut_valid_out),
        .dataOut_i (dut_data_out_i),
        .dataOut_q (dut_data_out_q)
    );

    rrc_iq_dsp u_gld (
        .clk       (gld_clk),
        .reset     (~algo_rst_n),
        .clk_enable(1'b1),
        .syncReset (gld_sync_rst),
        .validIn   (gld_valid_in),
        .dataIn_i  (gld_data_in_i),
        .dataIn_q  (gld_data_in_q),
        .validOut  (gld_valid_out),
        .dataOut_i (gld_data_out_i),
        .dataOut_q (gld_data_out_q)
    );

    wire cmp_done, any_mismatch;
    wire [31:0] dut_rep, gld_rep, max_abs_err;
    wire [15:0] mismatch_cnt, first_err_idx, sym_err_cnt;
    wire [7:0]  dut_valid_cnt, gld_valid_cnt;
    reg  [6:0]  ps_rd_addr;
    wire signed [31:0] ps_dut_i, ps_gld_i, ps_dut_q, ps_gld_q;

    rrc_dut_channel u_ch (
        .pl_clk              (clk),
        .sys_rst             (rst),
        .i_algo_rst_n        (algo_rst_n),
        .i_algo_clk_en       (algo_clk_en),
        .i_dut_fin           (dut_fin),
        .i_golden_fin        (gld_fin),
        .i_sample_len        (sample_len),
        .i_flush_len         (flush_len),
        .i_sym_offset        (sym_offset),
        .i_sym_step          (sym_step),
        .i_num_syms          (num_syms),
        .o_dut_stim_idx      (dut_stim_idx),
        .i_dut_stim_iq       (dut_stim_iq),
        .o_gld_stim_idx      (gld_stim_idx),
        .i_gld_stim_iq       (gld_stim_iq),
        .dut_clk             (dut_clk),
        .o_dut_sync_rst      (dut_sync_rst),
        .o_dut_valid_in      (dut_valid_in),
        .o_dut_data_in_i     (dut_data_in_i),
        .o_dut_data_in_q     (dut_data_in_q),
        .i_dut_valid_out     (dut_valid_out),
        .i_dut_data_out_i    (dut_data_out_i),
        .i_dut_data_out_q    (dut_data_out_q_mux),
        .golden_clk          (gld_clk),
        .o_gld_sync_rst      (gld_sync_rst),
        .o_gld_valid_in      (gld_valid_in),
        .o_gld_data_in_i     (gld_data_in_i),
        .o_gld_data_in_q     (gld_data_in_q),
        .i_gld_valid_out     (gld_valid_out),
        .i_gld_data_out_i    (gld_data_out_i),
        .i_gld_data_out_q    (gld_data_out_q),
        .o_cmp_done          (cmp_done),
        .o_any_mismatch      (any_mismatch),
        .o_dut_rep_word      (dut_rep),
        .o_gld_rep_word      (gld_rep),
        .o_mismatch_cnt      (mismatch_cnt),
        .o_first_err_idx     (first_err_idx),
        .o_dut_valid_cnt     (dut_valid_cnt),
        .o_gld_valid_cnt     (gld_valid_cnt),
        .o_max_abs_err       (max_abs_err),
        .o_sym_err_cnt       (sym_err_cnt),
        .i_ps_out_rd_addr    (ps_rd_addr),
        .o_ps_dut_out_i_rdata(ps_dut_i),
        .o_ps_gld_out_i_rdata(ps_gld_i),
        .o_ps_dut_out_q_rdata(ps_dut_q),
        .o_ps_gld_out_q_rdata(ps_gld_q)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer k;
    integer pass_cnt;

    task run_once;
        begin
            algo_clk_en = 1'b0;
            algo_rst_n  = 1'b0;
            repeat (4) @(posedge clk);
            algo_rst_n  = 1'b1;
            @(posedge clk);
            algo_clk_en = 1'b1;
            wait (cmp_done == 1'b1);
            repeat (2) @(posedge clk);
            algo_clk_en = 1'b0;
        end
    endtask

    initial begin
        rst          = 1'b1;
        algo_rst_n   = 1'b1;
        algo_clk_en  = 1'b0;
        inject_q_err = 1'b0;
        sample_len   = 8'd100;
        flush_len    = 8'd28;
        sym_offset   = 8'd32;
        sym_step     = 8'd2;
        num_syms     = 8'd34;
        exec_cycles  = 32'd136;
        ps_rd_addr   = 7'd0;
        pass_cnt     = 0;

        for (k = 0; k < 128; k = k + 1) begin
            stim_mem[k] = 32'd0;
        end
        // Impulse on I (+16384 = 1.0 in Q1.14) and -16384 on Q at sample 0
        stim_mem[0] = {16'sd16384, -16'sd16384};

        repeat (5) @(posedge clk);
        rst = 1'b0;
        repeat (2) @(posedge clk);

        // Test 1: Clean I/Q impulse match & impulse response check (h[16] = 31107 => 16384*31107>>1 = 254828544)
        run_once();
        ps_rd_addr = 7'd16;
        repeat (2) @(posedge clk);
        if (!any_mismatch && dut_valid_cnt == 8'd128 && gld_valid_cnt == 8'd128 &&
            ps_dut_i == 32'sd254828544 && ps_dut_q == -32'sd254828544) begin
            $display("[PASS] Test 1: I/Q impulse bit-exact match (valid=%0d, h16_i=%0d, h16_q=%0d)",
                     dut_valid_cnt, ps_dut_i, ps_dut_q);
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[FAIL] Test 1: mis=%0d vld=%0d/%0d i=%0d q=%0d",
                     any_mismatch, dut_valid_cnt, gld_valid_cnt, ps_dut_i, ps_dut_q);
        end

        // Test 2: Inject Q-channel sign-bit fault
        inject_q_err = 1'b1;
        run_once();
        if (any_mismatch && mismatch_cnt == 16'd128 && sym_err_cnt == 16'd34) begin
            $display("[PASS] Test 2: Q-channel fault detected (mis=%0d, symErr=%0d, maxAbs=0x%08x)",
                     mismatch_cnt, sym_err_cnt, max_abs_err);
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[FAIL] Test 2: mis=%0d cnt=%0d symErr=%0d",
                     any_mismatch, mismatch_cnt, sym_err_cnt);
        end

        // Test 3: Recovery check
        inject_q_err = 1'b0;
        run_once();
        if (!any_mismatch && mismatch_cnt == 16'd0 && sym_err_cnt == 16'd0) begin
            $display("[PASS] Test 3: Post-recovery clean match");
            pass_cnt = pass_cnt + 1;
        end else begin
            $display("[FAIL] Test 3: mis=%0d cnt=%0d", any_mismatch, mismatch_cnt);
        end

        if (pass_cnt == 3) begin
            $display("ALL_RRC_IQ_DSP_TB_PASSED (3/3)");
        end else begin
            $display("RRC_IQ_DSP_TB_FAILED (%0d/3)", pass_cnt);
        end
        $finish;
    end

endmodule
