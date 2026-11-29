#!/usr/bin/env python3
import time
import threading
import subprocess
import serial
import sys

def reader_thread(ser, stop_event, lines_collected):
    while not stop_event.is_set():
        try:
            line = ser.readline()
            if line:
                decoded = line.decode('utf-8', errors='replace').rstrip('\r\n')
                if decoded.strip():
                    print(f"[UART] {decoded}", flush=True)
                    lines_collected.append(decoded)
        except Exception as e:
            time.sleep(0.05)

def main():
    port = "COM9"
    baud = 115200
    print(f"Opening {port} at {baud} baud...", flush=True)

    try:
        ser = serial.Serial(port, baud, timeout=0.2)
    except Exception as e:
        print(f"Error opening {port}: {e}")
        sys.exit(1)

    ser.reset_input_buffer()
    lines_collected = []
    stop_event = threading.Event()

    t = threading.Thread(target=reader_thread, args=(ser, stop_event, lines_collected), daemon=True)
    t.start()

    print("Launching JTAG Download Script via XSDB...", flush=True)
    xsdb_path = r"C:\Xilinx\Vitis\2022.2\bin\xsdb.bat"
    jtag_script = r"C:\Project\ZYNQ_test\fault-9eg\fault-test-ps\run_jtag.tcl"
    working_dir = r"C:\Project\ZYNQ_test\fault-9eg\fault-test-ps"

    res = subprocess.run([xsdb_path, jtag_script], cwd=working_dir, capture_output=True, text=True)
    print("=== XSDB Output ===")
    print(res.stdout)
    if res.stderr:
        print("=== XSDB Stderr ===")
        print(res.stderr)

    print("Listening to UART output from physical silicon for 15 seconds...", flush=True)
    start_time = time.time()
    while time.time() - start_time < 15.0:
        time.sleep(0.5)

    stop_event.set()
    t.join(timeout=1.0)
    ser.close()
    print("Execution complete. Total lines captured:", len(lines_collected))

    with open(r"C:\Project\ZYNQ_test\fault-9eg\hardware_uart_log.txt", "w", encoding="utf-8") as f:
        for l in lines_collected:
            f.write(l + "\n")

if __name__ == "__main__":
    main()
