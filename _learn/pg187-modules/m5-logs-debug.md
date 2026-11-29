# M5 Logs, Error Injection, Checklist, Debug (PG187 App E/F/G/K)

> Extracted from PG187 v3.1. Usage-relevant chapters only. Page numbers are the printed page numbers of the manual, usable for citation.

## p.148

                                                                           Appendix E: Example UART Logs




                                                                                     Appendix E


Example UART Logs
       The following sections provide example logs that are based on the AMD UltraScale+™ FPGAs.
       These short examples from the SEM IP UART logs are a sample of the observable activity when
       the IP is configured in Mitigation and Testing mode with the Error Classification feature disabled,
       except where noted.




Initialization Report
        SEM_ULTRA_V3_1
        SC 01
        FS 04
        AF 01
        ICAP OK
        RDBK OK
        INIT OK
        SC 02
        O>




Status Report
       Non-SSI from Idle State
        I> S
        SN 00
        SC 00
        FC 00
        RI 00
        MF 0000BBB6
        TS 00000877
        TB XXXXXXXX
        CB XXXXXXXX
        CL 001
        I>




PG187 (v3.1) July 22, 2026
                                                                                  Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 148

## p.149

                                                                         Appendix E: Example UART Logs




       Non-SSI from Observation State
        O> S
        SN 00
        SC 02
        FC 00
        RI 00
        O>


       SSI from Idle State
        I> S
        SN 00
        SC 00
        FC 00
        RI 00
        MF 0000DD19
        TS 00000020
        TB XXXXXXXX
        CB XXXXXXXX
        CL 001
        SN 01
        SC 00
        FC 00
        RI 00
        MF 0000DD19
        TS 00000020
        TB XXXXXXXX
        CB XXXXXXXX
        CL 001
        SN 02
        SC 00
        FC 00
        RI 00
        MF 0000DD19
        TS 00000020
        TB XXXXXXXX
        CB XXXXXXXX
        CL 001
        I>


       SSI from Observation State
        0> S
        SN 00
        SC 02
        FC 40
        RI 00
        SN 01
        SC 02
        FC 40
        RI 00
        SN 02
        SC 02
        FC 40
        RI 00




PG187 (v3.1) July 22, 2026
                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                            149

## p.150

                                                                         Appendix E: Example UART Logs




Injection Commands
       Injection Is Enabled
        I> N C000A098000
        SC 10
        SC 00
        I>


       Injection Is Disabled
        I> N C000A098000
        SC 00
        I>




Enter Observation Command
        I> O
        SC 02
        O>




Enter Idle Command
        O> I
        SC 00
        I>




Enter Detect Only Command
        I> D
        SC 20
        D>




PG187 (v3.1) July 22, 2026
                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                            150

## p.151

                                                                         Appendix E: Example UART Logs




Software Reset Command
        I> R 04
        SEM_ULTRA_V3_1
        SC 01
        FS 04
        AF 01
        ICAP OK
        RDBK OK
        INIT OK
        SC 02
        O>




Frame Address Translation Command
        I> T C00051A090D
        0008000090D
        I>




Query Command
        I> Q C00051A090D
        (word 0 - 8-digit hex value)
        (word 1 - 8-digit hex value)
        ...
        (word 92 - 8-digit hex value)
        I>




External Memory Reads Command (Xmem)
        I> X 00000000
        94
        I>




Peek Command
        I> P 01
        00000001
        I>




PG187 (v3.1) July 22, 2026
                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                            151

## p.152

                                                                         Appendix E: Example UART Logs




Observation Error Reports
       1-bit Correctable ECC – Error Classification Disabled
        O>
        RI 00
        SC 04
        ECC
        TS 00000971
        PA 00180200
        LA 0000A098
        COR
        WD 22 BT 10
        END
        FC 00
        SC 08
        FC 40
        SC 02
        O>


       2-bit Correctable ECC With One Essential Bit – Error
       Classification Enabled
        O>
        RI 00
        SC 04
        ECC
        TS 00000971
        PA 00180200
        LA 0000A098
        COR
        WD 00 BT 01
        WD 00 BT 03
        END
        FC 00
        SC 08
        CLA
        WD 00 BT 03 LV 01
        END
        FC 40
        SC 02
        O>


       Uncorrectable ECC
        O>
        RI 00
        SC 04
        ECC
        TS 00000971
        PA 00180200
        LA 0000A098
        COR



PG187 (v3.1) July 22, 2026
                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                            152

## p.153

                                                                         Appendix E: Example UART Logs




        END
        FC 20
        SC 08
        FC 60
        SC 00
        I>


       CRC Error
        O>
        RI 00
        SC 04
        CRC
        TS 00000B4F
        FC 20
        SC 08
        FC 60
        SC 00
        I>


       AUX Error
        O>
        RI 00
        SC 04
        AUX
        TS 00000B4F
        FC 00
        SC 08
        FC 00
        SC 02
        O>


       ROM Error
        O>
        RI 00
        SC 04
        ROM
        TS 00000B4F
        FC 40
        SC 08
        FC 00
        SC 02
        O>




Detect Only Error Reports
       Detects the first error. then returns to idle.




PG187 (v3.1) July 22, 2026
                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                            153

## p.154

                                                                         Appendix E: Example UART Logs




       Correctable ECC
        D>
        RI 00
        ECC
        TS 00001034
        PA 00000000
        LA 00000000
        WD 00 BT 00
        FC 60
        SC 00
        I>

       In detect only mode, this error is not corrected.


       Uncorrectable ECC
        D>
        RI 00
        ECC
        TS 0000328D
        PA 00000000
        LA 00000000
        FC 60
        SC 00
        I>


       CRC Error
        D>
        RI 00
        CRC
        TS 00001866
        FC 60
        SC 00
        I>


       ROM Error
        z
        RI 00
        ROM
        TS 000002C6
        FC 60
        SC 00
        I>




PG187 (v3.1) July 22, 2026
                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                            154

## p.155

                                                                             Appendix E: Example UART Logs




       AUX Error
        D>
        RI 00
        AUX
        TS 00001BAC
        FC 60
        SC 00
        I>




Diagnostic Scan
       Scans device once for all errors. Reports all detected errors; next, returns to idle.


       Correctable 1-bit ECC
        I> U
        SC 40
        RI 00
        ECC
        TS 0000108D
        PA 00000000
        LA 00000000
        WD 00 BT 00
        SC 00
        I>

       In a diagnostic scan, the reported errors are not corrected.


       Uncorrectable ECC
        I> U
        SC 40
        RI 00
        ECC
        TS 000032EB
        PA 00000000
        LA 00000000
        SC 00
        I>


       Uncorrectable ECC followed by a Correctable ECC
        I> U
        SC 40
        RI 00
        ECC
        TS 000032EB
        PA 00000000
        LA 00000000



PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                155

## p.156

                                                                         Appendix E: Example UART Logs




        RI 00
        ECC
        TS 00003E08
        PA 018C0400
        LA 0000D500
        WD 00 BT 00
        SC 00
        I>


       No Error Detected
        I> U
        SC 40
        SC 00
        I>




PG187 (v3.1) July 22, 2026
                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                            156

## p.157

                                                                         Appendix F: Error Injection Guidance




                                                                                        Appendix F


Error Injection Guidance
       The SEM IP provides provision for error injection to support verification of the controller and
       evaluation of applications of the controller. Generally, the objective of the error injection exercise
       should drive the type of error injection that should be performed.

       Objective: Basic Error Injection Testing

       To perform this type of error injection, you are interested in achieving the following goals:

       • Confirm that the controller detects and corrects errors
       • Confirm that the system is logging errors that are detected and corrected as expected
       • Not interested in testing system behavior when error impacts design function

       Location of error injections:

       • Inject errors in ECC word of a frame.
       • For AMD UltraScale™ architecture, the ECC word spans between word 60 and 61 of each
         frame. AMD recommends injecting errors in the lower byte of word 61.
       • For AMD UltraScale+™ FPGAs and MPSoCs, the ECC word spans between word 45 and 46 of
         each frame. AMD recommends injecting errors in the low byte of word 46. Many UltraScale+
         devices contain configuration memory address ranges which are reserved for support of
         processing system integration (regardless of processing system presence or use). Error injected
         into these reserved configuration memory addresses are not detected. AMD recommends
         using linear frame addresses larger than 2/3 × Max Linear Frame as general guidance in
         selection of an address which maps to physically implemented configuration memory.

       By injecting errors in this location, the injected error does not interfere with the controller or
       design function.

       If the objective of error injection does not fall into this scope, open a support case for guidance.

       The following lists general guidance for injecting errors using the Monitor or Command interface
       from the controller:




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                      157

## p.158

                                                                         Appendix F: Error Injection Guidance




       • Perform error injection using Linear Frame Addresses (LFA). The valid range of address is
         from 0 to maximum LFA value –2. For example, the maximum frame for a XCKU040 device
         is 26,179. The valid range of addresses to inject errors are 0 to 26,177 (26,179 – 2).
         The maximum LFA value for a given device is recorded in Table 2: Maximum Number of
         Configuration Frames and this value is also reported by the controller in its status report (MF
         {8-digit hex value}).
       • Always perform a Query command before and after error injection to verify that the error
         injection was successful and the bit is not masked from reads and writes.
       • Inject one error at a time and confirm that the controller transitions to Injection state and
         returns to the Idle state again before performing the next injection. If the controller is not in
         Idle state, the error injection instruction can be dropped or lost.
       • AMD recommends using the Monitor or UART Interface to perform and monitor error
         injection because this interface provides the most verbose information.
       • When using the Command Interface, you must monitor the Status Interface to verify that the
         controller is in Idle before injecting any error and also to verify that controller transitions to
         error injection state after the command is given.
       • If a single bit error is injected and is not detected by the controller, inject an error to the same
         bit again before proceeding to inject an error in a different bit.
       • If injecting more than 1-bit at a time, you should back-out all the errors that are not corrected
         before performing another set of error injection. Alternatively, reprogram the device before
         resuming further error injection testing.

       Special considerations when injecting errors:

       • Due to masked and not implemented frames, there is a possibility that an error injected is not
         detected (hence not corrected). Performing a Query command before and after error injection
         gives insight on what to expect.
       • Usually frames that are masked are related to dynamic memory (DRP, SRL, etc.).
       • If an injected error caused the controller to report an uncorrectable error, reconfigure before
         doing anymore testing.




General Rules for Error Injection
       • For PL-only parts, use the valid range of addresses (0 to LFA-2) to inject errors.
       • For parts that have PS and PL, it is recommended to use linear frame addresses larger than
         2/3 × Max Linear Frame as general guidance in selection of an address which maps to
         physically implemented configuration memory.




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    158

## p.159

                                                                         Appendix F: Error Injection Guidance




       • Injection can also be done on ECC words, except when they do not exist (dummy frames) or
         are masked. Sometimes, there are scenarios when certain addresses can fail even if you inject
         into the injectable range. It is difficult to investigate or debug as this is related to the internal
         structure of the device and involves bit-tracking, which is confidential and unsupported. In
         such cases, try injecting into another address. The ability to inject an error into another
         address space validates the functioning of the SEM IP.




PG187 (v3.1) July 22, 2026
                                                                                      Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     159

## p.160

                                                                                                 Appendix G: IP Design Checklist




                                                                                                             Appendix G


IP Design Checklist
       The following checklist is provided with the SEM controller to assist your use and integration of
       the IP.

        Review the unsupported features (see Unsupported Features) when using the SEM IP to ensure compatibility with the
        design.
        Decide on your SEU mitigation approach and make trade-offs of different features available in the IP. See Key
        Considerations for SEM IP Adoption.
        Most would use the SEM controller in the Mitigation and Testing mode and in its default configuration as it enables SEU
        event detection and correction with the ability to inject errors, and has access to all the other convenience features in
        the Idle state. Others might opt to migrate to the Mitigation only mode during production to disable any error injection
        capabilities.
        Consider if your system would take different actions if the IP reports a correctable error, uncorrectable error, correctable
        error that is essential, etc. For example, if a correctable error that is not essential is detected, do nothing but if a
        correctable error that is essential is detected, reconfigure the device. At the minimum, you should log all errors that are
        detected using the Monitor or UART interface.
        Calculate a reliability estimation of a design (including SEM IP) using the pre-design (spreadsheet-based) SEU FIT
        estimation tool for your entire deployment to understand how frequently you can expect to log an error. The pre-design
        (spreadsheet-based) SEU FIT estimation tool can be downloaded from here: AMD Quality and Reliability Web Page
        Verify that the system clock provided to the controller follows the recommended guidelines. See System Clock Interface.
        The SEM controller expects the clock provided to it and the configuration primitives to be stable (no glitching and does not
        violate FMax ). If the initial clock is unstable, employ the use of a BUFGCE to buffer the clock and only enable the buffer
        when the clock is stable.
        Consider setting initial cap_gnt input to 0 and adding a master control switch on the signal to control when the controller
        initializes. cap_gnt should only be set to 1 when ICAP is ready.
        Consider adding a master control switch on the clock provided to the controller. This determines when the clock is stable
        and provides it to the controller.
        Check that all unused input ports are tied off as described in the individual sections of the Interface, see Interfaces. If the
        ports are not tied off correctly, the IP might not initialize.
        Review all the system-level considerations for each used interface as described in the individual sections of Interface, see
        Interfaces.
        For future debugging purposes, at the minimum AMD recommends buffering the Monitor Interface output into a FIFO.
        This information is required to debug any future issues. See Monitor Interface.
        For future debugging purposes, AMD recommends that the post-synthesis DCP of the design is stored to debug any future
        issues.
        When logging errors and location of the errored frame, use the Monitor or UART interface. See Monitor Interface and
        UART Interface. AMD discourages monitoring the FRAME_ECC interface.
        If you are having issues with the UART interface (message is garbled, characters are being dropped, etc), check your
        V_ENABLETIME value settings are compatible to the baud rate and clock frequency that you selected. Also, that the
        external device or terminal emulator that the UART interface is connected to is configured correctly. See Switching
        Behavior.
        Each SEM controller generated is specific to the device it is targeted for. Do not take a SEM controller generated for one
        device and use it for another device.




PG187 (v3.1) July 22, 2026
                                                                                                          Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                               160

## p.161

                                                                                                Appendix G: IP Design Checklist




        Check that the controller is correctly constrained as described in Constraining the Core.
        •   Clock period constraints for the controller icap_clk
        •   False path constraint on some asynchronous path between the controller and ICAP
        •   ICAP and FRAME_ECC constraints might need to be applied for successful placement
        It is not possible to observe controller behaviors in simulation but design simulations that instantiate the controller is
        supported. See Simulation.
        Do not place any pipeline registers between the controller and the FRAME_ECC/ICAP primitives outside what is delivered in
        the example design.
        Review Systems to consider if a system-level supervisory function is needed to monitor the Soft Error Mitigation solution.
        Consider using block RAM ECC to protect your block RAMs from SEUs and other methods to further increase the design
        resiliency to soft errors if the estimated FIT of the design is not within the intended budget.
        Integrate the SEM IP into your design cycle early and validate your design in hardware with it enabled. See Integration and
        Validation.
        When debugging issues, see Appendix K: Debugging for further guidance.
        For quick reference of how the IP should behave, see Figure 8: Valid State Transition Diagram for Mitigation Modes
        through Figure 10: Valid State Transition Diagram for Other Modes that describe the valid state transition diagrams of the
        controller.
        When performing error injection, execute a Query command before and after to verify the effects of the error injection.
        See Appendix F: Error Injection Guidance.




PG187 (v3.1) July 22, 2026
                                                                                                         Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                               161

## p.183

                                                                                              Appendix K: Debugging




                                                                                                Appendix K


Debugging
       This appendix includes details about resources available on the Support website and debugging
       tools.

       If the IP requires a license key, the key must be verified. The AMD Vivado™ design tools have
       several license checkpoints for gating licensed IP through the flow. If the license check succeeds,
       the IP can continue generation. Otherwise, generation halts with error. License checkpoints are
       enforced by the following tools:

       • Vivado synthesis
       • Vivado implementation
       • write_bitstream (Tcl command)

       Note: IP license level is ignored at checkpoints. The test confirms a valid license exists. It does not check IP
       license level.




Finding Help with AMD Adaptive Computing
Solutions
       To help in the design and debug process when using the core, the Support web page contains
       key resources such as product documentation, release notes, answer records, information about
       known issues, and links for obtaining further product support. The Community Forums are also
       available where members can learn, participate, share, and ask questions about AMD Adaptive
       Computing solutions.


       Documentation
       This product guide is the main document associated with the core. This guide, along with
       documentation related to all products that aid in the design process, can be found on the
       AMD Adaptive Support web page or by using the AMD Adaptive Computing Documentation
       Navigator. Download the Documentation Navigator from the Downloads page. For more
       information about this tool and the features available, open the online help after installation.




PG187 (v3.1) July 22, 2026
                                                                                            Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                              183

## p.184

                                                                                        Appendix K: Debugging




       Answer Records
       Answer Records include information about commonly encountered problems, helpful information
       on how to resolve these problems, and any known issues with an AMD Adaptive Computing
       product. Answer Records are created and maintained daily to ensure that users have access to
       the most accurate information available.

       Answer Records for this core can be located by using the Search Support box on the main AMD
       Adaptive Support web page. To maximize your search results, use keywords such as:

       • Product name
       • Tool message(s)
       • Summary of the issue encountered

       A filter search is available after results are returned to further target the results.

       Master Answer Record for the Core
       AR 63609.


       Technical Support
       AMD Adaptive Computing provides technical support on the Community Forums for this AMD
       LogiCORE™ IP product when used as described in the product documentation. AMD Adaptive
       Computing cannot guarantee timing, functionality, or support if you do any of the following:

       • Implement the solution in devices that are not defined in the documentation.
       • Customize the solution beyond that allowed in the product documentation.
       • Change any section of the design labeled DO NOT MODIFY.

       To ask questions, navigate to the Community Forums.




Debug Tools
       There are many tools available to address SEM Controller design issues. It is important to know
       which tools are useful for debugging various situations.




PG187 (v3.1) July 22, 2026
                                                                                       Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                   184

## p.185

                                                                                  Appendix K: Debugging




       Vivado Design Suite Debug Feature
       The AMD Vivado™ Design Suite debug feature inserts logic analyzer and virtual I/O cores
       directly into your design. The debug feature also allows you to set trigger conditions to capture
       application and integrated block port signals in hardware. Captured signals can then be analyzed.
       This feature in the Vivado IDE is used for logic debugging and validation of a design running in
       AMD devices.

       The Vivado logic analyzer is used to interact with the logic debug LogiCORE IP cores, including:

       • ILA 2.0 (and later versions)
       • VIO 2.0 (and later versions)

       See the Vivado Design Suite User Guide: Programming and Debugging (UG908).


       Reference Boards
       Various AMD development boards support the SEM Controller core. These boards can be used
       to prototype designs and establish that the core can communicate with the system.

       The UltraScale architecture evaluation board used is KCU105.




Simulation Debug
       For details about simulating a design in the AMD Vivado™ Design Suite, see the Vivado Design
       Suite User Guide: Logic Simulation (UG900).




Hardware Debug
       Hardware issues can range from link bring-up to problems seen after hours of testing. This
       section provides debug steps for common issues. The AMD Vivado™ debug feature is a valuable
       resource to use in hardware debug. The signal names mentioned in the following individual
       sections can be probed using the debug feature for debugging the specific problems.


       General Checks
       Ensure that all the timing constraints for the core were properly incorporated from the example
       design and that all constraints were met during implementation.




PG187 (v3.1) July 22, 2026
                                                                                 Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                185

## p.186

                                                                                      Appendix K: Debugging




       • Does it work in post-place and route timing simulation? If problems are seen in hardware but
         not in timing simulation, this could indicate a PCB issue. Ensure that all clock sources are
         active and clean.
       • If using MMCMs in the design, ensure that all MMCMs have obtained lock by monitoring the
         locked port.
       • If your outputs go to 0, check your licensing.




Interface Debug
       Monitor Interface
       While using the Monitor Interface is optional, AMD strongly recommends having a method in
       place to connect the Monitor Interface. The Monitor Interface provides information that is crucial
       in debugging potential problems or answering questions that might arise. The UART helper block
       provided in the example design is a UART that can be connected to a standard RS232 port, or to
       USB through a USB-to-UART bridge.

       If this connection is not available in the system, at the minimum, AMD strongly recommends you
       to buffer the output of Monitor Interface into a FIFO and the data can be post-processed for
       debugging purposes.

       If neither of these options are possible, the Monitor Interface needs to be correctly tied-off for
       the IP to complete initialization correctly. See Monitor Interface for guidance. If this is not done
       correctly, the IP hangs in the initialization state.

       To confirm the SEM controller is operational, observe the initialization report issued by the SEM
       controller over the Monitor Interface. It generally has the following form:

        SEM_ULTRA_V3_1
        SC 01
        FS 03
        AF 01
        ICAP OK
        RDBK OK
        INIT OK
        SC 02
        O>

       The first line lists the core version. The third line indicates the SEM controller feature set, which
       is a summary of the SEM controller core options selected when the core was generated.

       If the UART helper block is used, and the initialization report appears scrambled or garbage
       characters appear, verify that the terminal program communication settings match those listed in
       Switching Behavior and UART Interface.




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    186

## p.187

                                                                                     Appendix K: Debugging




       Also, verify that the frequency of the actual clock provided to the SEM controller coupled with
       the UART helper block V_ENABLETIME parameter value, yields a standard baud rate and that
       the terminal program communication settings match the bit rate. This is described in Equation
       11: V_Enable Time and Equation 12: V_Enable Time Example.

       If the SEM controller cannot achieve communication with the FPGA configuration logic through
       the ICAP primitive, the initialization report does not get past the ICAP line, and OK is not
       present because the controller cannot communicate with the FPGA configuration logic. In such a
       scenario, the initialization report looks like the following:

        SEM_ULTRA_V3_1
        SC 01
        FS 03
        AF 01
        ICAP

       If this happens, it is necessary to determine why the ICAP is not responding. Some possible items
       to check:

       • Ensure the instantiation of the ICAP is correct for the device being used.
       • Ensure that no other process is blocking the ICAP.
          Verify no JTAG access is occurring and that SelectMAP persist is not set.
       • The connection between the SEM controller and the ICAP must be direct, unless the ICAP
         sharing is implemented. Never add pipelining between the SEM controller and the ICAP.

       As documented in Unsupported Features the SEM controller is not compatible with POST_CRC,
       POST_CONFIG_CRC, or any other related constraints. If the initialization report does not get
       past the ICAP, RDBK, or INIT lines, verify that none of these have been used.


       Status Interface
       If the Monitor Interface is not available for debugging, you should also verify that the IP
       completes its initialization state correctly and the behavior is normal. The valid state transitions
       of the IP can be found in Figure 8: Valid State Transition Diagram for Mitigation Modes through
       Figure 10: Valid State Transition Diagram for Other Modes.




Additional Error Injection Options
       In addition to Linear Frame Address (LFA), error injections can also be performed using Physical
       Frame Address (PFA). This alternate format can be used for the error injection commands
       executed from both the Monitor (or UART) and Command Interfaces.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                   187

## p.188

                                                                                                Appendix K: Debugging




       Table 36: Additional UART Commands for Error Injection

                         Command                                           UART Command Set
        Error Injection Using PFA               “N {10-digit hex value}”
                                                UltraScale = Binary value = 0sst trrr rrrc cccc cccc cmmm mmmm
                                                wwww wwwb bbbb
                                                UltraScale+ = Binary value = 00ss 0ttt rrrr rrcc cccc cccc mmmm
                                                mmmm wwww wwwb bbbb


                                                Table 36: Additional UART Commands for Error
                                                Injection

                                                       Binary Value                            Equals to
                                                 ss                            Hardware slr number (2-bit)
                                                 tt                            Block type (2-bit for UltraScale or 3-bit
                                                 or                            for UltraScale+)
                                                 ttt
                                                 rrrrrr                        Row address (6-bit)
                                                 cccccccccc                    Column address (10-bit)
                                                 mmmmmmm                       Minor address (7-bit for UltraScale or 8-
                                                                               bit for UltraScale+)
                                                 wwwwwww                       Word address (7-bit)
                                                 bbbbb                         Bit address (5-bit)


                                                Valid in Idle state. Valid for Mitigation and Testing, Detect and Testing, or
                                                Emulation modes only.




PG187 (v3.1) July 22, 2026
                                                                                              Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                     188

## p.189

                                                                                                Appendix K: Debugging




       Table 37: Additional Command Format for Error Injection

                                                                 Command_code[n – 1:0] Format
                         Command
                                                  n = 40 for UltraScale and n = 44 for UltraScale+ Devices

        Error Injection Using PFA               UltraScale = Binary value = 0sst trrr rrrc cccc cccc cmmm mmmm
                                                wwww wwwb bbbb
                                                UltraScale+ = Binary value = 00ss 0ttt rrrr rrcc cccc cccc mmmm
                                                mmmm wwww wwwb bbbb


                                                Table 37: Additional Command Format for Error
                                                Injection

                                                       Binary Value                            Equals to
                                                 ss                            Hardware slr number (2-bit)
                                                 tt                            Block type (2-bit for UltraScale or 3-bit
                                                 or                            for UltraScale+)
                                                 ttt
                                                 rrrrrr                        Row address (6-bit)
                                                 cccccccccc                    Column address (10-bit)
                                                 mmmmmmm                       Minor address (7-bit for UltraScale or 8-
                                                                               bit for UltraScale+)
                                                 wwwwwww                       Word address (7-bit)
                                                 bbbbb                         Bit address (5-bit)


                                                Valid when controller is in Idle state. Valid for Mitigation and Testing,
                                                Detect and Testing, or Emulation modes only.




Clocking
       AMD recommends the clock to be sourced from an oscillator and brought in from a pin directly
       to the SEM controller. While the likelihood of an SEU event hitting the configuration cells
       associated with creating the clock internally from a PLL or mixed-mode clock manager (MMCM)
       is very small, it is best to strive for the highest reliability possible. However, if a PLL or MMCM
       output or other logic is used to generate the clock, ensure the clock never violates the SEM
       controller minimum period at any time, including during design start-up or prior to PLL/MMCM
       lock.

       When clock management is used, suppress the clock toggling to the SEM controller until after
       the clock is stable. For example use a BUFGMUX or BUFGCE to keep the SEM controller clock
       from toggling until PLL/MMCM lock is achieved.

       If an unstable clock is provided to the IP, the SEM controller might behave in the following
       method:




PG187 (v3.1) July 22, 2026
                                                                                              Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                      189

## p.190

                                                                                   Appendix K: Debugging




       • Boot and initialization sequences not consistently completed
       • IP completes initialization but reports fatal error soon after entering observation




Device Dependency
       Each SEM controller generated is specific to the device it is targeted for. If a controller design
       checkpoint (DCP) is generated for one device and later used in a larger design targeted for a
       different device and hardware, the IP completes its boot and initialization process but it does not
       function correctly.




Design Properties and Constraints
       The SEM controller initializes and manages the FPGA integrated silicon features for soft
       error mitigation and when included in a design, do not include any design constraints or
       options that would enable the built-in detection functions. For example, do not set POST_CRC,
       POST_CONFIG_CRC, or any other related constraints. Similarly, do not include options to disable
       GLUTMASK. The default value of YES is required to prevent false error detections by the SEM
       controller.




PG187 (v3.1) July 22, 2026
                                                                                  Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 190
