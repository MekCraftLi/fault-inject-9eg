%% gen_rrc_filter.m
% 使用 MATLAB R2026a (rcosdesign + dsphdl.FIRFilter + HDL Coder) 生成:
%   1) 纯移位加减/触发器流水线 RRC 匹配滤波器 Verilog RTL (CSD/Factored-CSD, 0 DSP, 0 LUTRAM)
%   2) 两套标准通信基带测试向量及精确 1:1 定点黄金输出 (rrc_vectors.h)

function gen_rrc_filter(outRtlDir, outHeaderPath)
    if nargin < 1 || isempty(outRtlDir)
        outRtlDir = fullfile(pwd, 'fault-9eg.srcs', 'sources_1', 'dut', 'rrc_hdl');
    end
    if nargin < 2 || isempty(outHeaderPath)
        outHeaderPath = fullfile(pwd, 'fault-test-ps', 'application', 'rrc_vectors.h');
    end

    %% 1. 设计 RRC 匹配滤波器系数 (span=6, sps=4 -> 25 taps, rolloff=0.35)
    rolloff = 0.35;
    span    = 6;
    sps     = 4;
    h_float = rcosdesign(rolloff, span, sps, 'sqrt'); % sum(h.^2) == 1
    ntaps   = length(h_float);

    % 固定定点系数格式: sfix16_En15
    coef_nt = numerictype(1, 16, 15);
    h_fi    = fi(h_float, coef_nt, 'RoundingMethod', 'Nearest', 'OverflowAction', 'Saturate');

    % 校核匹配滤波零码间串扰 (Tx * Rx = RC)
    rc_float = conv(double(h_fi), double(h_fi));
    peak_idx = ntaps; % 1-based center index (=25 -> 0-based index 24)
    peak_val = rc_float(peak_idx);
    isi_pts  = [fliplr(peak_idx - sps:-sps:1), peak_idx + sps:sps:length(rc_float)];
    max_isi  = max(abs(rc_float(isi_pts)));
    fprintf('[RRC] taps=%d beta=%.2f span=%d sps=%d peak=%.6f max_ISI=%.6e\n', ...
        ntaps, rolloff, span, sps, peak_val, max_isi);
    if max_isi > 5e-3
        error('RRC quantized zero-ISI check failed: max_isi=%g', max_isi);
    end

    %% 2. 构建 dsphdl.FIRFilter 并生成纯 CSD Verilog RTL
    if ~exist(outRtlDir, 'dir')
        mkdir(outRtlDir);
    end

    % 使用临时工作目录跑 codegen，再将纯净 .v 文件拷贝到目标 RTL 目录
    tmpWork = fullfile(tempdir, 'rrc_hdl_codegen');
    if exist(tmpWork, 'dir')
        rmdir(tmpWork, 's');
    end
    mkdir(tmpWork);

    dutFile = fullfile(tmpWork, 'rrc_mf_csd.m');
    fid = fopen(dutFile, 'w');
    fprintf(fid, 'function [dataOut, validOut] = rrc_mf_csd(dataIn, validIn, syncReset)\n');
    fprintf(fid, '%%#codegen\n');
    fprintf(fid, 'persistent fir;\n');
    fprintf(fid, 'if isempty(fir)\n');
    fprintf(fid, '    h = [ ...\n');
    for k = 1:ntaps
        sep = ',';
        if k == ntaps, sep = ''; end
        fprintf(fid, '        %.10f%s ...\n', h_float(k), sep);
    end
    fprintf(fid, '    ];\n');
    fprintf(fid, '    fir = dsphdl.FIRFilter( ...\n');
    fprintf(fid, '        ''Numerator'', h, ...\n');
    fprintf(fid, '        ''FilterStructure'', ''Direct form transposed'', ...\n');
    fprintf(fid, '        ''CoeffMultiplier'', ''CSD/Factored-CSD'', ...\n');
    fprintf(fid, '        ''ResetInputPort'', true, ...\n');
    fprintf(fid, '        ''CoefficientsDataType'', numerictype(1, 16, 15), ...\n');
    fprintf(fid, '        ''OutputDataType'', ''Full precision'');\n');
    fprintf(fid, 'end\n');
    fprintf(fid, '[dataOut, validOut] = fir(dataIn, validIn, syncReset);\n');
    fprintf(fid, 'end\n');
    fclose(fid);

    oldDir = pwd;
    cleanupObj = onCleanup(@() cd(oldDir));
    cd(tmpWork);

    hdlcfg = coder.config('hdl');
    hdlcfg.TargetLanguage = 'Verilog';
    hdlcfg.GenerateHDLTestBench = false;
    hdlcfg.SynthesizeGeneratedCode = false;
    hdlcfg.ResetType = 'Asynchronous';
    hdlcfg.ScalarizePorts = 'DUTLevel';

    codegenDir = fullfile(tmpWork, 'out');
    codegen('-config', hdlcfg, 'rrc_mf_csd', ...
        '-args', {fi(0, 1, 16, 15), true, false}, '-d', codegenDir);

    srcVDir = fullfile(codegenDir, 'rrc_mf_csd', 'hdlsrc');
    vFiles = dir(fullfile(srcVDir, '*.v'));
    if isempty(vFiles)
        error('No Verilog files generated in %s', srcVDir);
    end
    % 清空旧 .v 并拷贝新生成 RTL
    oldVs = dir(fullfile(outRtlDir, '*.v'));
    for k = 1:length(oldVs)
        delete(fullfile(outRtlDir, oldVs(k).name));
    end
    for k = 1:length(vFiles)
        copyfile(fullfile(srcVDir, vFiles(k).name), fullfile(outRtlDir, vFiles(k).name));
    end
    fprintf('[RRC] Copied %d Verilog files to %s\n', length(vFiles), outRtlDir);

    %% 3. 用同配置 dsphdl.FIRFilter 生成精确 1:1 定点黄金测试向量
    in_nt     = numerictype(1, 16, 15);
    num_syms  = 10;
    syms      = [1, -1, 1, 1, -1, -1, 1, -1, 1, -1]; % 10 BPSK symbols
    tx_up     = zeros(1, num_syms * sps);
    tx_up(1:sps:end) = 0.5 * syms;                   % 0.5 缩放置留足余量防输入溢出
    tx_clean  = conv(tx_up, double(h_fi));           % length = 40 + 24 = 64 samples

    rng(20261130, 'twister');
    % 加性高斯白噪声 (~6 dB Es/N0 相对符号脉冲能量)
    sig_pow   = mean(tx_clean(13:52).^2);
    noise_std = sqrt(sig_pow / (10^(6/10)));
    tx_noisy  = max(min(tx_clean + noise_std * randn(size(tx_clean)), 0.98), -0.98);

    stim_sets = {
        fi(tx_clean, in_nt, 'RoundingMethod', 'Nearest', 'OverflowAction', 'Saturate'), ...
        fi(tx_noisy, in_nt, 'RoundingMethod', 'Nearest', 'OverflowAction', 'Saturate')
    };
    set_names = {'Clean BPSK RRC Zero-ISI', 'AWGN Noisy BPSK RRC (SNR~6dB)'};

    sample_len = length(tx_clean); % 64
    flush_len  = 32;               % 冲刷 25 阶滤波器尾波并覆盖流水延迟
    total_in   = sample_len + flush_len; % 96
    sym_offset = ntaps - 1;        % 24 (Tx 12 + Rx 12 = 24, 0-based)
    sym_step   = sps;              % 4

    % 用完全一致的 dsphdl.FIRFilter 实例逐拍模拟 (含 2 拍 syncReset + 96 拍 validIn + 16 拍等待 validOut 排空)
    fir_sim = dsphdl.FIRFilter( ...
        'Numerator', h_float, ...
        'FilterStructure', 'Direct form transposed', ...
        'CoeffMultiplier', 'CSD/Factored-CSD', ...
        'ResetInputPort', true, ...
        'CoefficientsDataType', numerictype(1, 16, 15), ...
        'OutputDataType', 'Full precision');

    all_out_q32 = cell(1, 2);
    all_out_raw = cell(1, 2);
    for s = 1:2
        release(fir_sim);
        reset(fir_sim);
        % 模拟硬件上电/每轮前 2 拍 syncReset=1, validIn=0
        for r = 1:2
            fir_sim(fi(0, in_nt), false, true);
        end
        x_pad = [stim_sets{s}, fi(zeros(1, flush_len), in_nt)];
        outs_raw = int64([]);
        for k = 1:total_in + 16
            if k <= total_in
                [y, v] = fir_sim(x_pad(k), true, false);
            else
                [y, v] = fir_sim(fi(0, in_nt), false, false);
            end
            if v
                outs_raw(end+1) = int64(storedInteger(y)); %#ok<AGROW> % signed 33-bit En30
            end
        end
        if length(outs_raw) ~= total_in
            error('Expected %d valid outputs, got %d', total_in, length(outs_raw));
        end
        % PL 比较与 BRAM 输出均取 dataOut[32:1] (arithmetic >> 1 -> sfix32_En29)
        outs_q32 = int32(floor(double(outs_raw) / 2.0));
        all_out_raw{s} = outs_raw;
        all_out_q32{s} = outs_q32;

        % 核查全部 10 个最佳采样点符号判决是否 100% 正确
        samp_vals = double(outs_q32(sym_offset + 1 : sym_step : sym_offset + 1 + (num_syms - 1) * sym_step));
        pred_syms = sign(samp_vals);
        ber_cnt = sum(pred_syms ~= syms);
        fprintf('[RRC Set %d: %s] valid=%d peak_sample=%.4f sym_errs=%d/%d\n', ...
            s-1, set_names{s}, length(outs_q32), max(abs(double(outs_q32))) / 2^29, ber_cnt, num_syms);
        if ber_cnt ~= 0
            error('Symbol decision error in MATLAB golden vector Set %d!', s-1);
        end
    end

    %% 4. 导出 C++ 头文件 rrc_vectors.h 给 PS 使用
    hdrDir = fileparts(outHeaderPath);
    if ~exist(hdrDir, 'dir'), mkdir(hdrDir); end
    hf = fopen(outHeaderPath, 'w');
    fprintf(hf, '// Auto-generated by scripts/matlab/gen_rrc_filter.m (MATLAB R2026a)\n');
    fprintf(hf, '#ifndef RRC_VECTORS_H\n#define RRC_VECTORS_H\n\n#include <stdint.h>\n\n');
    fprintf(hf, 'constexpr uint32_t RRC_NUM_TAPS     = %dU;\n', ntaps);
    fprintf(hf, 'constexpr uint32_t RRC_SPS          = %dU;\n', sps);
    fprintf(hf, 'constexpr uint32_t RRC_SPAN         = %dU;\n', span);
    fprintf(hf, 'constexpr uint32_t RRC_SAMPLE_LEN   = %dU;\n', sample_len);
    fprintf(hf, 'constexpr uint32_t RRC_FLUSH_LEN    = %dU;\n', flush_len);
    fprintf(hf, 'constexpr uint32_t RRC_VALID_LEN    = %dU;\n', total_in);
    fprintf(hf, 'constexpr uint32_t RRC_EXEC_CYCLES  = %dU; // 2 syncReset + 96 in + 16 drain\n', total_in + 18);
    fprintf(hf, 'constexpr uint32_t RRC_SYM_OFFSET   = %dU;\n', sym_offset);
    fprintf(hf, 'constexpr uint32_t RRC_SYM_STEP     = %dU;\n', sym_step);
    fprintf(hf, 'constexpr uint32_t RRC_NUM_SYMS     = %dU;\n', num_syms);
    fprintf(hf, 'constexpr uint32_t RRC_TOL_MAX_ERR  = 0x01000000U; // 1/32 @ Q2.29 (~3.1%% amplitude, zero BER)\n\n');

    fprintf(hf, 'static const int8_t RRC_TX_SYMS[RRC_NUM_SYMS] = {');
    for k = 1:num_syms
        if k > 1, fprintf(hf, ', '); end
        fprintf(hf, '%d', syms(k));
    end
    fprintf(hf, '};\n\n');

    fprintf(hf, 'static const int16_t RRC_COEF_Q15[RRC_NUM_TAPS] = {\n    ');
    h_int = int32(storedInteger(h_fi));
    for k = 1:ntaps
        if k > 1, fprintf(hf, ', '); end
        if mod(k-1, 8) == 0 && k > 1, fprintf(hf, '\n    '); end
        fprintf(hf, '%d', h_int(k));
    end
    fprintf(hf, '\n};\n\n');

    for s = 1:2
        x_int = int32(storedInteger(stim_sets{s}));
        fprintf(hf, 'static const int16_t RRC_STIM_SET%d[RRC_SAMPLE_LEN] = {\n    ', s-1);
        for k = 1:sample_len
            if k > 1, fprintf(hf, ', '); end
            if mod(k-1, 8) == 0 && k > 1, fprintf(hf, '\n    '); end
            fprintf(hf, '%d', x_int(k));
        end
        fprintf(hf, '\n};\n\n');

        y_int = all_out_q32{s};
        fprintf(hf, 'static const int32_t RRC_GOLDEN_Q29_SET%d[RRC_VALID_LEN] = {\n    ', s-1);
        for k = 1:total_in
            if k > 1, fprintf(hf, ', '); end
            if mod(k-1, 6) == 0 && k > 1, fprintf(hf, '\n    '); end
            fprintf(hf, '%d', y_int(k));
        end
        fprintf(hf, '\n};\n\n');
    end
    fprintf(hf, '#endif // RRC_VECTORS_H\n');
    fclose(hf);
    fprintf('[RRC] Generated %s\n', outHeaderPath);
end
