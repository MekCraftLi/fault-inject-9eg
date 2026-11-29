# M3 Designing with the Core (PG187 Ch4)

> Extracted from PG187 v3.1. Usage-relevant chapters only. Page numbers are the printed page numbers of the manual, usable for citation.

## p.51

                                                                                    Chapter 4: Designing with the Core




                                                                                                       Chapter 4


Designing with the Core
       This chapter includes guidelines and additional information to facilitate designing with the core.




General Design Guidelines
       This section describes the steps required to turn the AMD UltraScale™ architecture SEM
       controller into a fully-functioning design with user-application logic.

             IMPORTANT! Not all implementations require all the design steps listed in this chapter. Follow the logic
             design guidelines in this manual carefully.


       Use the Example Design as a Starting Point
       The SEM controller core has an example design that can be implemented in an FPGA and used to
       understand the behavior of the IP.

       The system-level example design encapsulates the SEM controller and various primitives and
       helper blocks that serve to interface the Controller to other devices, as shown in Figure
       24: Example Design Block Diagram for Non-SSI Devices.

       For designs targeting stacked silicon interconnect (SSI) devices, the system-level example design
       provides the example of how to mitigate soft errors in each SLR and should be used at the
       minimum as a guidance. For more information on the delivered example design, see Chapter 6:
       Example Design and for the system-level port solutions, see Port Descriptions.

             TIP: AMD recommends integrating the <component_name>_support_wrapper.v and all of its
             submodules into the user design, as this contains all integral logic of the total Soft Error Mitigation solution.
             The solution has been fully verified as delivered. See Structural Options.


       Know the Degree of Difficulty
       The SEM controller design can be challenging to implement, and the degree of difficulty is further
       influenced by:

       • Maximum system clock frequency
       • Targeted device architecture



PG187 (v3.1) July 22, 2026
                                                                                                 Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                     51

## p.52

                                                                         Chapter 4: Designing with the Core




       • Nature of your application
       • Level of device congestion

       All SEM implementations need careful attention to system performance requirements. Hence,
       it is strongly recommended that the IP is integrated in the early stages of the design cycle.
       Pipelining, logic mapping, placement constraints, and logic duplication are all methods that help
       boost system performance.

             IMPORTANT! Do not add any pipeline registers between the SEM controller and ICAP and FRAME_ECC
             primitives as it alters and corrupts the behavior of the SEM controller.


       Keep It Registered
       To simplify timing and increase system performance in an FPGA design, keep all inputs and
       outputs registered between your application and the core. This means that all inputs and outputs
       from your application should come from, or connect to a flip-flop. While registering signals might
       not be possible for all paths, it simplifies timing analysis and makes it easier for the AMD tools to
       place and route the design.


       Recognize Timing Critical Signals
       The XDC provided with the example design for the core identifies the critical signals and the
       timing constraints that should be applied. For further information, see Constraining the Core.


       Make Only Allowed Modifications
       The SEM controller core is not user-modifiable. Do not make modifications, as they can have
       adverse effects on system timing. Supported user configurations of the SEM controller core can
       only be made by selecting the options from within the AMD Vivado™ Design Suite tool when the
       core is generated. See Customizing and Generating the Core.


       Integrate and Validate Early
       The SEM IP core has a small programmable logic footprint, but activates the programmable logic
       configuration memory system. Integrate and validate your system with the SEM IP as early as
       possible and incrementally include as much functionality as practical that provides the most time
       for system evaluation under representative workloads. This recommendation complements the
       commonly used bottom-up design approach, facilitating design reuse and IP-based design.

       For more information, see Integration and Validation.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     52

## p.53

                                                                             Chapter 4: Designing with the Core




       Review the IP Checklist
       For ease of use, a checklist is available that summarizes all the considerations you should
       evaluate when using the SEM IP. See Appendix G: IP Design Checklist.




Structural Options
       The IP Customization dialog box includes Structural Options which provides location choices
       for the configuration primitives and the available helper blocks. These options specify different
       permutations of the IP boundary that enable the delivered IP solution to function either as a
       standalone core with a simplified interface or as a part of a larger design with greater access to
       the SEM controller interfaces. These options minimize the scope of HDL modifications required
       when integrating the solution into the user design, while also providing flexibility for different
       uses of the IP core.

       There are two levels of hierarchy which are called:

       • <component_name>_support
       • <component_name>_support_wrapper

       The following figures show two hierarchies where the configuration primitive is either in the core
       or in the example design. In these figures, <component_name> is the name of the generated
       core.

       The difference between the two hierarchies is the boundary of the core and where the helper
       blocks are instantiated. It is controlled using the Structural Options in the SEM controller
       customization Vivado Integrated Design Environment (IDE).

       Note: For UltraScale implementations targeting SSI devices, only the configuration primitive included in the
       example design is supported.




PG187 (v3.1) July 22, 2026
                                                                                         Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                          53

## p.54

                                                                                                     Chapter 4: Designing with the Core




                                     Figure 4: Configuration Primitive Included in Core
                  System-Level Design Example


                                                System-Level Solutions (<component_name>_support_wrapper)


                                                        Support Layer (<component_name>, DCP)



                                VIO
                                                                    Configuration Logic

                                                                                 FRAME                      UART Helper Block
                                                                   ICAP
                                                                                  ECC
                                VIO




                                VIO                                                                          SPI Flash Master
                                                                      SEM Controller
                                                                                                               Helper Block




                                VIO



                                                     BUFGCE




                                                                                                                                X25731-091321




                        Figure 5: Configuration Primitive Included in Example Design
                  System-Level Design Example


                                                System-Level Solutions (<component_name>_support_wrapper)


                                                       Support layer (<component_name>_support)



                               VIO
                                                                    Configuration Logic

                                                                                 FRAME                      UART Helper Block
                                                                   ICAP
                                                                                  ECC
                               VIO




                               VIO                                   SEM Controller                         SPI Flash Master
                                                                (<component_name>, DCP)                       Helper Block




                               VIO



                                                    BUFGCE




                                                                                                                                X25732-091321




PG187 (v3.1) July 22, 2026
                                                                                                                      Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                          54

## p.55

                                                                                Chapter 4: Designing with the Core




       Note: AMD recommends integrating the <component_name>_support_wrapper level hierarchy into
       the design as it contains all integral logic of the total Soft Error Mitigation solution and has been fully
       verified as delivered.

             IMPORTANT! If you choose not to integrate the example design, attention needs to be paid to the
             system-level requirements and recommendation for each interface in the following sections.


       Configuration Primitive Included in Core
       Select this option if you do not have other logic requiring access to ICAP and FRAME_ECC
       primitives; next, these primitives are included in the core, and connection to and from the
       primitives and the SEM controller are automatically connected and not visible as core ports.

       Note: This option is not available for designs targeting UltraScale SSI devices.


       Configuration Primitive Included in Example Design
       Select this option if you have other logic requiring access to ICAP and FRAME_ECC primitives;
       next, the primitives are instantiated in the example design hierarchy.




Interfaces
       This section provides details on how to apply the core in your design and is organized based on
       the different interfaces available for the IP. Each section discusses the purpose of the interface,
       how to use it, its behavior, and how to integrate it into a larger system.


       ICAP Interface
       The ICAP Interface should be connected to the ICAP primitive as described in ICAP Interface.
       The icap_clk port of this interface is also the main input clock to the IP. The following System
       Clock Interface section describes the requirements for this clock.


       System Clock Interface
       The following recommendations exist for the system input clock. These recommendations
       are derived from the FPGA data sheet requirements for clock signals applied to the FPGA
       configuration system: Duty Cycle: 45% minimum, 55% maximum.

       The higher the frequency of the input clock, the lower the mitigation latency of the solution.
       Therefore, faster is better. There are several important factors that must be considered in
       determination of the maximum input clock frequency:




PG187 (v3.1) July 22, 2026
                                                                                          Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                           55

## p.56

                                                                         Chapter 4: Designing with the Core




       • Frequency must not exceed FPGA configuration system (ICAP) maximum clock frequency.
         Consult the device data sheet for the target device for this information.
       • Frequency must not exceed the maximum clock frequency as reported in the static timing
         analyzer. This is generally not a limiting constraint.

       Based on the fully synchronous design methodology, additional considerations arise in clock
       frequency selections that relate to the timing of external interfaces and the system-level design
       example is used:

       • If the out-of-the-box classification feature using a dedicated SPI flash to store classification
         data is used:
       • The SPI bus timing budget must be evaluated to determine the maximum SPI bus clock
         frequency. For more information on a sample analysis, see Appendix H: SPI Bus Timing
         Budget.
       • The SPI bus clock is the input clock divided by two; therefore, the input clock cannot exceed
         twice the maximum SPI bus clock frequency.
       • If the UART helper block and UART interface is used for communicating with the controller:
       • The input clock and the serial interface baud rate are related by an integer multiple of 16. For
         very high baud rates or very low input clock frequencies, the solution space might be limited if
         standard baud rates are desired.
       • A sample analysis is provided in Switching Behavior.

       System-Level Requirements
       The system clock is absolutely critical to the controller and therefore needs to be provided
       from the most reliable source possible. To achieve the very highest reliability, the clock must be
       connected as directly as possible to the controller. This means the use of an external oscillator of
       the desired frequency, connected directly to a pin associated directly with a global clock buffer.

       The inclusion of any additional logic or interconnect into the clock path results in additional
       configuration memory being used to control the connection of the clock to the controller. This
       additional memory has a negative effect on the estimated controller FIT. Although the impact is
       small, it is best to strive for high reliability unless it poses a significant burden.

       When additional logic exists on the clock path (for example, clock management blocks, or
       logic-based clock division), care must be taken to guarantee by design that the maximum clock
       frequency of the FPGA configuration system and the maximum clock frequency of the system-
       level design example and controller are not transiently violated.

       For example, the clock output of a delay-locked loop (DLL) or phase-locked loop (PLL) might be
       “out of specification” while those functions lock. One method of handling this is to use a global
       clock buffer with enable (BUFGCE). Only enable the global clock buffer after lock is achieved. As
       an example, the system-level clock in the example design is distributed using a BUFGCE where
       the clock enable is tied High.



PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                      56

## p.57

                                                                         Chapter 4: Designing with the Core




       The system-level design example, the controller, and the configuration system are all static. This
       means, any clock frequency can be used up to the specified maximum allowed by the FPGA
       configuration system or the maximum clock frequency of the system-level design example and
       controller (whichever is lower). However, higher clock rates result in faster mitigation of errors,
       which is desirable.

       After considering the factors, select an input clock frequency that satisfies all requirements.


       FRAME_ECC Interface
       The FRAME_ECC Interface should be connected to the FRAME_ECC primitive as described in
       FRAME_ECC Interface.

       For UltraScale+ SSI devices, each SLR has its own FRAME_ECC interface and each of these
       interfaces must be connected to the FRAME_ECC primitive that is placed in that SLR.


       ICAP Arbitration Interface
       This interface is provided as a convenience for use in systems where the ICAP primitive is shared
       between multiple functions or when there is a need to manage the SEM controller access to the
       ICAP. Ideally, this interface should be driven by a user-defined ICAP arbiter that controls when
       the different functions have ICAP control and when the SEM controller has access to the ICAP.
       For more information of the mechanism to sharing the ICAP with the SEM controller, contact
       AMD.

       The following figure shows how the SEM controller behaves when the ICAP arbitration signals
       are manipulated. There are two potential starting points:

       • Controller is in an Observation, Detect only, or Diagnostic Scan state (Starting point 1 in the
         diagram)
       • Controller is being brought up the first time after configuration (Starting point 2 in the
         diagram)

       The white blocks indicates states in which the IP expects to have sole access to the ICAP. The
       shaded blocks indicates the states in which the IP is not accessing the ICAP.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     57

## p.58

                                                                                                            Chapter 4: Designing with the Core




                           Figure 6: ICAP Arbitration Switching Behavior Flow Diagram




                                          Starting point 1: Controller in
                                                  Observation or
                                                  Detect only or                                            Controller in State After
                                                 Diagnostic Scan                                                 Initializationb
                                                     Stateb


                       False
                                                                                   Limitations to cap_rel
                                                                                        assertion c



                                                   Arbiter sets                                          Controller in Initialization
                                                   cap_rel = 1?                                                    State
                                 True,
                  Controller transitions to Idle state
                                                                                   True, Controller transitions to
                                                                                         Initialization state


                                                 Controller in Idle
                                                                                                            Arbiter sets (cap_gnt = 1
                                                      Statea                        False                      and cap_rel = 0)?a

                  Arbiter continues to assert
                          cap_rel = 1


                                                  Controller sets                                             Controller Start Boot
                                                   cap_req = 0a                                                    Processa


                                                               Arbiter should now set
                     False                                           cap_gnt = 0
                                                                                        True
                                                Controllers checks                                              Controller sets
                                                 (cap_gnt = 0 and                                                cap_req = 1a
                                                   cap_rel = 0)?a




                                                                                                         Starting point 2: Clock
                                                                                                          provided to IP after
                                                                                                             configurationa
               Notes:
               a
                 SEM controller continues to be Idle state. Now, the controller has no access to the ICAP primitive.
               b
                 See Table 2-1.
               c
                 When IP is configured in "Detect-only" mode, cap_rel should not be asserted when the IP is transitioning from
               Initialization to Detect-only state. If this occurs, the IP does not release it's access to ICAP correctly. To
               workaround this limitation, do not assert cap_rel when the IP is in Idle and the previous state is Initialization.
                                                                                                                                        X16281-111517




       When using the ICAP Arbitration Interface to relinquish the IP control of its ICAP access (by
       manipulating the cap_rel and cap_gnt signals), the IP reboots and reinitializes (identical to
       performing software reset) after the accessed is granted again. Because the IP has no knowledge
       of whether the configuration memory or settings was manipulated while its access to ICAP was
       halted, this is the safest method to ensure that the controller functions correctly after ICAP
       access is granted back to the IP.



PG187 (v3.1) July 22, 2026
                                                                                                                            Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                                  58

## p.59

                                                                         Chapter 4: Designing with the Core




       If this behavior is undesirable, you can alternatively perform the following manual steps to halt
       the IP access to the ICAP:

       1. Command controller to Idle state.
       2. Take over the ICAP access and perform the desired operation(s).
       3. After you have completed the desired operation and relinquished access to ICAP, command
          the controller back to the state you desire (Observation, Detect only, etc.).
       4. Using these steps does not cause the IP to reboot and initialize but you are responsible
          to ensure that the configuration memory and setting have not been manipulated while
          performing your own operations on the ICAP. This is critical to ensure that the SEM
          controller continues to function correctly.

       If the ICAP sharing function is not used, tie off the interface inputs in the following method:

       • cap_gnt = High
       • cap_rel = Low

       Switching Behavior
       The switching characteristics are illustrated in the following figure. It starts with the SEM
       controller booting up. Next, it asserts the cap_req signal to request access to the ICAP. It
       continuously asserts this signal as long as it needs access to the ICAP. At some point in time, the
       external ICAP arbiter asserts the cap_gnt signal which informs the controller that it now has
       ICAP control. The IP enters the Initialization state when cap_gnt is asserted. After initialization
       completes, the IP enters the Observation state.

       While the SEM controller is in the Observation state, the ICAP arbiter asserts the cap_rel
       signal, indicating to the IP that it needs to release the ICAP. Subsequently the SEM controller
       automatically transitions to the Idle state and deasserts its cap_req signal. Next, the ICAP
       arbiter deasserts the cap_gnt and cap_rel signals. Now, the IP asserts the cap_req signal
       and starts the boot process. When cap_gnt is asserted, the IP enters the Initialization state.
       After the initialization completes, the IP enters the Observation state.

                               Figure 7: ICAP Arbitration Switching Behavior




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     59

## p.60

                                                                         Chapter 4: Designing with the Core




       System-Level Requirements
       This interface should be used in a system that has more than one block that needs to access the
       ICAP. For such systems, an arbiter should be designed to manage and control the hand-off of the
       ICAP between different blocks.


       Status Interface
       Direct, logic-signal-based event reporting is available from the Status Interface. The Status
       Interface can be used for many purposes, but its use is entirely optional. This interface reports
       three different types of information:

       • State: Indicates what a controller is doing.

       • Flags: Identifies the type of error detected.

       • Heartbeat: Indicates configuration memory scanning is active.

       For UltraScale SSI implementations of the system-level example design, there is a controller
       instance on each SLR and therefore an independent Status Interface per SLR.

       For UltraScale+ SSI implementations of the system-level example design, there is only one
       controller instance that is connected to a single ICAP in the master SLR and FRAME_ECC
       primitives in each SLR. As a result, there is only one Status Interface but there are n number of
       heartbeat signals (where n is the number of SLR) because the configuration memory is scanned in
       each SLR in parallel.

       Regardless of the implementation, in majority cases the desired signals from the Status Interface
       should be brought to I/O pins on the FPGA. The system-level design example brings all of the
       signals to the I/O pins.

       Externally, the status signals can be connected to indicators for viewing, or to another device for
       observation. To properly capture event reporting, the switching behavior of the Status Interface
       must be accounted for when interfacing to another device.

       The Status Interface can become unwieldy, especially in UltraScale SSI implementations, due to
       the number of signals. Only the heartbeat event is unique to the Status Interface. The other
       information is also available on the Monitor Interface.

       The signals in the Status Interface are generated by sequential logic processes in controllers using
       the clock supplied to the system-level design example. As a result, the pulse widths are always an
       integer number of clock cycles.

       States
       The SEM controller has nine valid states:




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     60

## p.61

                                                                                                                                             Chapter 4: Designing with the Core




       • Initialization
       • Observation
       • Correction
       • Classification
       • Idle
       • Injection
       • Detect only
       • Diagnostic Scan
       • Fatal Error

       The following figures illustrate the valid states and state transitions for each IP mode.

                                   Figure 8: Valid State Transition Diagram for Mitigation Modes

                                                                             All other                                            Correctable
                                                                            commands                                                 Error




              Initialization                    Complete               Observation                   Error detected           Correction                         Classify     Classification
            status_initialization = 1,        Initialization         status_observation = 1,                               status_correction = 1,                 error      status_classification = 1,
                 status_* = 0 a                                           status_* = 0 a                                        status_* = 0 a                                     status_* = 0 a
                                                                                                                          Set FC flag before exiting                         Set FC flag before exiting


                                                                                                                Idle
                                                                                 Observation                  command                                  Uncorrectable
                                            Software reset                        command                                                                  Error




                                                                              True
                                         Error Injectionb                                                    Idled                               All other
                                          status_injection = 1,                                         status_* = 0 a                          commands
                                              status_* = 0 a               Error injection
                                                                            commandc

                                                                                                                                          True
                                                                                Idle                                                 (after a single
                                                                             Command                                                 device sweep
                                                                              or Error                                                completes)
                                                                             Detected


                                                          Detect Only                          Detect-only
                                                                                                                Diagnostic Scan
                                                       status_detect_only= 1,                  Command
                                                                                                                   Command                      Diagnostic Scan
                                                            status_* = 0 a                                                                  status_diagnostic_scan = 1,
                                                   Set FC flag = 60 before exiting                                                                 status_* = 0 a
                                                      (when error is detected)


           Notes:
           a
             status_* consists of status_observation, initialization, correction, injection, classification, detect only, and diagnostic_scan (omitting the
           signal that has already been defined in the state).
           b
             Only available in Mitigation and testing mode.
           c
             Only SC flag is updated before IP exits a state.
           d
             This is a true Idle state where the IP is not scanning any configuration frames.
           Transition to Fatal Error state is not shown.
                                                                                                                                                                                                 X25733-091321




PG187 (v3.1) July 22, 2026
                                                                                                                                                                       Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                                                                                    61

## p.62

                                                                                                                                        Chapter 4: Designing with the Core




                        Figure 9: Valid State Transition Diagram for Detect Modes



                                                                Software
                                                                  reset                                                    True
                            Initialization                                                    Idlec                                             Error Injectionb
                          status_initialization = 1,                                        status_* = 0 a                Inject                 status_injection = 1,
                               status_* = 0 a                                                                              error                     status_* = 0 a


                                                       Detect-only                                                             Diagnostic
                            Complete                   Command                                                                    Scan
                          initialization                                                                                       Command

                                                                                   Idle                 True
                                                                                Command            (after a single
                                     Detect Only                                 or Error          device sweep
                                   status_detect_only = 1,                      Detected            completes)              Diagnostic Scan
                                        status_* = 0 a                                                                     status_diagnostic_scan = 1,
                               Set FC flag = 60 before exiting                                                                    status_* = 0 a
                                  (when error is detected)

                           Notes:
                           a
                             status_* consist of status_observation, initialization, correction, injection, classification, detect_only,
                           and diagnostic_scan (omitting the signal that has already been defined in the state).
                           b
                             Only available in Detect and Testing mode.
                           c
                             This is a true Idle state where the IP is not scanning any configuration frames.
                           SC flag is updated before IP exits a state

                                                                                                                                                                 X15990-030416




                        Figure 10: Valid State Transition Diagram for Other Modes

                                                                                                              All other
                                                                                                             commands


                                                                 Software
                                                                   reset                                                    True
                               Initialization                                                  Idlec                                            Error Injectionb
                           status_initialization = 1,            Complete                   status_* = 0 a                 Inject                status_injection = 1,
                                status_* = 0 a                 initialization                                               error                    status_* = 0 a



                                                                                                                                   Diagnostic
                                                  Detect-only                                                                         Scan
                                                  Command                                                                          Command

                                                                                   Idle                  True
                                                                                Command             (after a single
                                      Detect Only                                or Error           device sweep
                                    status_detect_only = 1,                     Detected             completes)              Diagnostic Scan
                                         status_* = 0 a                                                                     status_diagnostic_scan = 1,
                                Set FC flag = 60 before exiting                                                                    status_* = 0 a
                                   (when error is detected)



                            Notes:
                            a
                              status_* consist of status_observation, initialization, correction, injection, classification, detect_only,
                            and diagnostic_scan (omitting the signal that has already been defined in the state).
                            b
                              Only available in Emulation mode.
                            c
                              This is a true Idle state where the IP is not scanning any configuration frames.
                            SC flag is updated before IP exits a state
                                                                                                                                                                X25734-121825




       These state changes are reported in more detail by the Monitor Interface. For more information,
       see Monitor Interface.

       The detailed description of each state is given in the following sections.




PG187 (v3.1) July 22, 2026
                                                                                                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                                                           62

## p.63

                                                                         Chapter 4: Designing with the Core




       Initialization
       The controller is held inactive by the FPGA global set/reset signal. At the completion of
       configuration, the FPGA configuration system deasserts the global set/reset signal and the
       controller boots. The controller maintains all seven state bits on the Status Interface deasserted
       through the boot process.

       The controller polls its cap_gnt and cap_rel input during boot to determine if it has been
       granted permission to enter the Initialization state and begin using ICAP. Unless an external ICAP
       arbiter is used to drive these signals, the cap_gnt signal should be High and cap_rel should be
       Low.

       During the Initialization state, status_initialization is asserted High. Initialization
       includes some internal housekeeping, in addition to directly observable events such as the
       generation of an initialization report on the Monitor Interface. The specific activities include:

       • First readback cycle during which the frame-level ECC checksums are computed.
       • Second readback cycle during which the device-level CRC checksum is computed.

       At the completion of initialization, the controller transitions to the Observation, Detect only, or
       Idle state depending on the IP mode.

       Zynq UltraScale+ MPSoC Considerations
       Implementations that use the AMD Zynq™ UltraScale+™ MPSoCs must provide the SEM
       Controller access to the ICAP interface. This is performed by clearing the PCAP PR bit in the
       PS Configuration Security Unit (CSU) pcap_ctrl register.

       During boot of the Zynq UltraScale+ MPSoC Processing System (PS), access to the configuration
       logic in the device is given to the PS through the Processor Configuration Access Port (PCAP).
       This provides a path for the PS bootloader to download a bitstream to the Zynq UltraScale+
       MPSoC Programmable Logic (PL). When the PS bootloader is completed, the PS and PCAP
       remain in control of the configuration logic to support partial reconfiguration of the PL by the PS.

       However, while the PS and PCAP are in control of the configuration logic, the PL and ICAP
       are locked out of the configuration logic. For the SEM controller to function, configuration logic
       access must be transferred to the ICAP. This is accomplished by clearing the pcap_pr (Bit[0]) in
       the PS CSU pcap_ctrl register (pcap_ctrl, address 0xFFCA3008 ). To confirm that the SEM
       controller has access to the configuration logic, ICAP_AVAIL can be monitored. If ICAP_AVAIL =
       0, a higher priority master such as MCAP, PCAP, or JTAG has control of the configuration logic. If
       ICAP_AVAIL = 1, the SEM controller has access to the configuration.

       For more information regarding PCAP, see the Zynq UltraScale+ Device Technical Reference Manual
       (UG1085).




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       63

## p.64

                                                                           Chapter 4: Designing with the Core




       When software running on the PS has completed all necessary PCAP activity, it clears PCAP_PR
       and sets the GPIO connected to the controller icap_grant input, allowing the controller
       to proceed with initialization. The signal applied to the icap_grant input must be properly
       synchronized to the icap_clk signal.

       Although the software implementation of this behavior is outside the scope of this document,
       there are two application notes that can provide you with guidance on how to integrate the SEM
       controller with a PS. See Integrating LogiCORE SEM IP in Zynq UltraScale+ Devices (XAPP1298) and
       XAPP1303.

       For detailed information about software development for Baremetal and Linux environments, see
       the Zynq UltraScale+ MPSoC: Software Developers Guide (UG1137) and BSP and Libraries Document
       Collection (UG643).

       Observation (Mitigation Modes Only)
       The controller spends virtually all of its time in the Observation state. During the Observation
       state, status_observation is asserted High and the controller observes the FPGA
       configuration system for indication of error conditions, in addition to ECC-based ROM and
       auxiliary errors.

       If no error exists and the controller receives a command (from either the Command Interface or
       the Monitor Interface), the controller processes the received command. Only two commands are
       supported in the Observation state, the Enter Idle and Status Report commands. The controller
       ignores all other commands.

       • Enter Idle: This command can be applied through either the Command Interface or the
         Monitor Interface. This is used to idle the controller so that other commands can be
         performed. This command causes the controller to transition to the Idle state.

       • Status Report: This command provides some diagnostic information, and can be helpful as a
         mechanism to “ping” the controller. This command is only supported on the Monitor Interface.

       In the event an error is detected, the controller reads additional information from the
       configuration logic in preparation for a correction attempt. After the controller has gathered
       the available information, it transitions to the Correction state.

       Correction (Mitigation Modes Only)
       The controller attempts to correct errors in the Correction state. The controller always passes
       through the Correction state, even if correction is not successful. During the correction state,
       status_correction is asserted High.

       If the error is a CRC-only error, the controller sets status_uncorrectable and generates a
       report on the Monitor Interface; next, it transitions to the Classification state. If the error is not a
       CRC-only error, it attempts to correct the error using algorithmic methods.




PG187 (v3.1) July 22, 2026
                                                                                      Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       64

## p.65

                                                                            Chapter 4: Designing with the Core




       If the error is correctable, the controller performs active partial reconfiguration to rewrite
       the frame with the corrected contents and clears status_uncorrectable. Otherwise, the
       controller sets status_uncorrectable. In either case, the controller generates a correction
       report on the Monitor Interface and transitions to the Classification state.

              TIP: status_uncorrectable should be sampled at the falling edge of status_correction.


       Classification (Mitigation Modes Only)
       The controller classifies errors in the Classification state. The controller always passes through
       the Classification state, even if error classification is disabled. During the Classification state,
       status_classification is asserted High.

       All errors signaled as uncorrectable during the Correction state are signaled as essential. The only
       reason an error can be uncorrectable is because it cannot be located. In this circumstance, the
       controller cannot look up the error to determine whether it is essential. The controller asserts
       status_essential, generates a classification report on the Monitor Interface, and transitions
       to the Idle state. After an uncorrectable error is encountered, the controller does not continue
       looking for errors. Now, the FPGA must be reconfigured.

              TIP: status_essential should be sampled at the falling edge of status_classification. This
              signal is sticky and does not update until the controller corrects and classifies the next error.

       The treatment of errors signaled as correctable during the Correction state depends on
       the controller option setting. If error classification is disabled, all correctable errors are
       unconditionally signaled as essential. If error classification is enabled, the controller generates
       an essential bits data request on the Fetch Interface.

       In the system-level design example, the SPI flash master helper block translates this essential
       bits data request into a read of the external memory. The returned data is provided to the
       controller by the SPI flash master helper block. With this data, the controller determines whether
       it is essential. In all cases, the controller generates a classification report on the Monitor
       Interface, changes status_essential as appropriate, and transitions to the Observation state
       to resume looking for errors.

       Idle
       When the controller enters the Idle state, it disables the built-in configuration memory scan and
       checks. Therefore, SEU events are not detected or corrected by the IP. This state is used for
       testing and debugging purposes. The Idle state is indicated by the deassertion of all seven state
       bits on the Status Interface. The following table summarizes the commands available from this
       state and which interface these commands can be applied through.




PG187 (v3.1) July 22, 2026
                                                                                       Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        65

## p.66

                                                                                      Chapter 4: Designing with the Core




       Table 26: Idle State – Available Commands

                  Command                                 Description                                   Availability
        Enter observation              This command is used to return the controller           Command and Monitor Interface
                                       to the Observation state so that errors can be
                                       detected. It is only valid for IP configured for
                                       mitigation modes. This command is ignored by the
                                       IP in other modes.
        Enter detect only              This command is used to direct the controller           Command and Monitor Interface
                                       to perform continuous monitoring of the
                                       configuration memory for errors. When an error
                                       is detected, it is reported through the monitor
                                       interface and the controller transitions to the Idle
                                       state.
        Enter diagnostic scan          This command is used to direct the controller to        Command and Monitor Interface
                                       perform a single scan of the device configuration
                                       memory and reports all frame level ECC errors
                                       it detects through the monitor interface. After
                                       completing a single pass of the configuration
                                       memory, the controller automatically transitions to
                                       the Idle state.
        Error injection                These commands direct the controller to perform         Command and Monitor Interface
                                       error injections. Multi-bit errors can be constructed
                                       by injecting multiple single bit errors.
        Software reset                 This command directs the controller to perform a        Command and Monitor Interface
                                       software reset (reboots and re-initializes the SEM
                                       controller).
        Full status report             This command provides comprehensive diagnostic          Monitor Interface Only
                                       information, and can be helpful as a mechanism
                                       to “ping” the controller. This command is only
                                       supported on the monitor interface.
        Configuration Frame Reads      This command provides the ability to read the           Monitor Interface Only
        (Query command)                contents of the configuration memory. AMD
                                       recommends performing a Query command
                                       before and after performing an error injection on
                                       a configuration address to set the expectations
                                       of the IP behavior. For more information, see
                                       Configuration Memory Masking.
        Configuration Register Reads   This command provides the ability to read the           Monitor Interface Only
        (Peek command)                 contents of the Configuration registers.

        Frame Address Translation      Convert Linear Frame Address (LFA) addresses to         Monitor Interface Only
        (Translate command)            Physical Frame Address (PFA) addresses and vice-
                                       versa.
        External Memory Reads          This command provides the ability to read the           Monitor Interface Only
        (Xmem command)                 contents of an external memory device.



       For more information of how to generate the above commands, see Command Interface and
       Monitor Interface.




PG187 (v3.1) July 22, 2026
                                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                    66

## p.67

                                                                         Chapter 4: Designing with the Core




       Detect Only
       The controller executes error detection monitoring in the Detect only state. In this state, the
       controller continuously monitors the device configuration memory for errors (frame level ECC
       and device level CRC), and ECC-based ROM and auxiliary errors. When an error is detected, the
       controller reports the error through the Monitor Interface. Next, the controller transitions to the
       Idle state.

       Only one command is supported in Detect only state, the Enter Idle command. The controller
       ignores all other commands.

       • Enter Idle: This command can be applied through either the Command Interface or the
         Monitor Interface. This is used to idle the controller so that other commands can be
         performed. This command causes the controller to transition to the Idle state.

       The controller enters the Detect only state in two cases:

       • Case 1: Controller is configured in Detect mode which means that it transitions into the
         Detect only state once it completes initialization.

       • Case 2: Controller is commanded to enter the state from Idle state. The command can be
         given through the Command or Monitor Interface.

       Diagnostic Scan
       The controller executes a diagnostic scan in the Diagnostic Scan state. In this state, the controller
       performs a single scan of the device configuration memory and reports all frame level ECC errors
       it detects through the Monitor Interface. After completing a single pass of the configuration
       memory, the controller transitions to the Idle state.

       The controller does not accept any commands while in the Diagnostic Scan state.

       The controller enters the Diagnostic Scan state only when it is commanded to do so from the Idle
       state. The command can be given through the Command or Monitor Interface.

       Injection (Mitigation and Testing, Detect and Testing, or Emulation Modes
       Only)
       The controller performs error injections in the Injection state. When error injection is enabled,
       the controller only passes through the Injection state in response to a valid error injection
       command issued from the Idle state. If error injection is disabled or the error injection
       command is not valid, the controller does not transition to this state. During the Injection state,
       status_injection is asserted High.

       The error injection process is a simple read-modify-write to invert one configuration memory bit
       at an address specified as part of the error injection command. The controller always transitions
       from the Injection state back to the Idle state.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       67

## p.68

                                                                         Chapter 4: Designing with the Core




       Multi-bit errors can be constructed by repeated error injection commands, each resulting in a
       transition through the Injection state.

       Fatal Error
       The controller enters the Fatal Error state when it detects an internal inconsistency. Although
       very unlikely, it is possible for the controller to halt operations due to soft errors that affect
       the controller-related configuration memory or the controller design state elements. The Fatal
       Error state can be indicated by the assertion of all seven state bits on the Status Interface, and
       potentially with a fatal error report message (HLT). This condition is non-recoverable and the
       FPGA must be reconfigured.

       Switching Behavior
       The collective switching behavior of the state signals status_initialization,
       status_observation, status_correction, status_classification,
       status_injection, status_detect_only, and status_diagnostic_scan are
       illustrated in the following figure. In the figure, the status_[state] signal represents the
       seven state signals, as a group, which can be considered an indication of the controller state.

                   Figure 11: Status Interface State Signals Switching Characteristics




       System-Level Requirements
       Monitoring the status signals for completion of the Initialization state and transition to the
       Observation/Idle/Detect only state (depending on the mode) and fatal errors are good practices
       in ensuring the IP behaves as expected. For other system-level recommendations to monitor the
       health and state of the SEM controller IP, see Systems.

       Flags
       The status_uncorrectable and status_essential signals are flags used to indicate
       whether the error detected is correctable and/or essential. If the Classification feature is
       disabled, the status_essential signal asserts and stays asserted after the first error is
       detected and corrected. These signals are only valid in mitigation modes and are set when the
       controller is in the correction or classification states, respectively. In Detect modes, both these
       flags are asserted after an error is detected.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       68

## p.69

                                                                             Chapter 4: Designing with the Core




       Switching Behavior
       In mitigation modes, the switching behavior of the flag signals, status_uncorrectable and
       status_essential, is relative to the exit from the states where these flags are updated, as
       illustrated in the following figures. The figures illustrate a window of time when the flags are valid
       with respect to transitions out of the state in which they can be updated. Specific flag values are
       not shown in the waveform.

         Figure 12: Status Interface Uncorrectable Flag Switching Characteristics (Mitigation
                                               Modes)




            Figure 13: Status Interface Essential Flag Switching Characteristics (Mitigation
                                                 Modes)




       In detect modes, both these flags are asserted when an error is detected right before the
       controller transitions into the Idle state.

       System- Level Requirements
       In the case where the IP detects an uncorrectable error, the system-level design must assess
       what action must be taken. If the Classification feature is enabled, the system-level design should
       also consider what action must be taken if an essential error has been detected and corrected.
       System-level action taken is dependent on the overall SEU mitigation goal of the design. At a
       minimum, AMD recommends that a system log is generated indicating these conditions have
       occurred.

       Note: When the SEM controller detects an uncorrectable error (when in its Correction state), it stops
       monitoring the configuration memory for SEUs and transitions into the Idle state.

       For other system-level recommendations to monitor the health and state of the SEM controller
       IP, see Systems.



PG187 (v3.1) July 22, 2026
                                                                                        Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                         69

## p.70

                                                                                            Chapter 4: Designing with the Core




       Heartbeat
       This signal is used to monitor the status of the configuration readback system (readback CRC) or
       any manual scanning of the configuration memory that is performed by the SEM controller. It is
       a direct output from the readback process and is active during the Observation, Detect only, and
       Diagnostic Scan states. After entering the Observation, Detect only, or Diagnostic Scan state,
       the heartbeat signal becomes active when the readback process is scanning for errors. The first
       heartbeat pulse observed during the Observation, Detect only, and Diagnostic Scan states must
       be used to arm any circuit that monitors for loss of heartbeat. In all other states, the heartbeat
       signal behavior is unspecified.

       Switching Behavior
       The switching behavior of the heartbeat signal, status_heartbeat, is illustrated in the
       following figure.

                      Figure 14: Status Interface Heartbeat Switching Characteristics




                                                      ≤ N1 clk cycles

             1. N = 250K for UltraScale and UltraScale+ devices when controller is in Observation or Detect only state.


       Due to the small pulse widths involved, approaches such as sampling the Status Interface signals
       through embedded processor general purpose I/O (GPIO) using software polling are not likely to
       work. Instead, use other approaches such as using counter/timer inputs, edge-sensitive interrupt
       inputs, or inputs with event capture capability.

       System-Level Requirements
       Monitoring the heartbeat signal while the controller is in the Observation, Detect only, or
       Diagnostic Scan state is a good indicator of the overall health and function of the IP. Because
       of the varying gap sizes between the heartbeats due to device dependency, system clock, ICAP
       clock, and the current state of the IP, AMD recommends that an error is flagged if the heartbeat
       stops for more than one second. For other system-level recommendations to monitor the health
       and state of the SEM controller IP, see Systems.


       Command Interface
       The Command Interface provides a simple interface if you want to transition to the Idle,
       Observation, Detect only, or Diagnostic Scan state, perform error injections or software resets.
       The Command Interface consists of an input command, input strobe, and an output busy signal
       implementing a simple parallel input port with a busy output. This interface is optional. If not
       used, all inputs can be tied Low.



PG187 (v3.1) July 22, 2026
                                                                                                          Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                     70

## p.71

                                                                             Chapter 4: Designing with the Core




       This interface accepts the following types of commands:

       • Command to enter Idle state (suspend normal scanning)
       • Command to enter Observation state (resume normal scanning)
       • Command to enter Detect only state (resume normal scanning with no correction)
       • Command to enter Diagnostic Scan state (perform diagnostic scan of all configuration
         memory in the device and report all frame level ECC errors)
       • Command to perform a software reset (reboot and initialize)
       • Inject error at a frame address

       To execute the commands, the Status Interface must be monitored because some of the
       commands only execute if the IP is in Observation, Idle, or Detect only state.

       Each command generated through the Command Interface is reflected and reported on the
       Monitor Interface.

       Note: The Monitor Interface is the comprehensive and preferred interface for user interaction with the IP.
       See Monitor Interface.

       For UltraScale SSI implementations of the system-level example design, there is a controller
       instance on each SLR with all controller instances receiving the signals from the Command
       Interface. For UltraScale+ SSI implementations of the system-level example design, there is one
       controller instance for the entire device, identical to the monolithic implementation. In many
       cases, signals from the Command Interface can be brought to I/O pins on the FPGA.

       This interface can be driven both from internal to the FPGA (for example connected to the
       Vivado Design Suite debug feature) or connected to another device for control through

       I/O pins. In the latter case, the timing requirements of the Command Interface must be
       accounted for to properly capture supplied commands when interfacing to another device. See
       Switching Behavior.

       Commands
       Commands are presented by applying a value to the command_code bus and pulsing the
       command_strobe signal. After a command is presented, the command_busy signal asserts and
       stays asserted until the command has been queued. Do not present another command until the
       command_busy signal deasserts. The following table lists all the commands and how to generate
       them. The following sections describe the commands in detail.




PG187 (v3.1) July 22, 2026
                                                                                        Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                          71

## p.72

                                                                                          Chapter 4: Designing with the Core




       Table 27: Commands

                                                                       Command_code[n – 1:0] Format
                      Command
                                                        n = 40 for UltraScale and n = 44 for UltraScale+ Devices

        Directed State Change to Idle              UltraScale = 1110 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                                   UltraScale+ = 1110 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                                   xxxx
                                                   x = Don’t care
                                                   Valid when controller in Observation and Detect only states.
        Error Injection Using LFA                  UltraScale = 1100 0000 0ssL LLLL LLLL LLLL LLLL wwww wwwb bbbb
                                                   UltraScale+ = 1100 0000 0000 ssLL LLLL LLLL LLLL LLLL wwww wwwb
                                                   bbbb


                                                   Table 27: Commands

                                                               Binary Value                              Equals to
                                                   ss                                       Hardware slr number (2-bit)
                                                                                            Valid range: 0..3
                                                   LLLLLLLLLLLLLLLLL                        Linear frame address (17-bit for
                                                   or                                       UltraScale or 18-bit for UltraScale+)
                                                   LLLLLLLLLLLLLLLLLL                       Valid range: 0..Max Frame – 2

                                                   wwwwwww                                  Word address (7-bit)
                                                                                            UltraScale, valid range: 0..122
                                                                                            Other, valid range: 0..92
                                                   bbbbb                                    Bit address (5-bit)
                                                                                            Valid range: 0..31


                                                   Valid when controller in Idle state. Valid for Mitigation and Testing, Detect
                                                   and Testing, or Emulation modes only. For additional guidance on how to use
                                                   error injection to test a design, see Appendix F: Error Injection Guidance.
        Directed State Change to Observation       UltraScale = 1010 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                                   UltraScale+ = 1010 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                                   xxxx
                                                   x = Don’t care
                                                   Valid when controller in Idle state. Valid for mitigation modes only.
        Directed State Change to Detect only       UltraScale = 1111 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                                   UltraScale+ = 1111 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                                   xxxx
                                                   x = Don’t care
                                                   Valid when controller in Idle state.
        Directed State Change to Diagnostic Scan   UltraScale = 1101 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                                   UltraScale+ = 1101 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                                   x = Don’t care
                                                   Valid when controller in Idle state.




PG187 (v3.1) July 22, 2026
                                                                                                      Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                              72

## p.73

                                                                                   Chapter 4: Designing with the Core




       Table 27: Commands (cont'd)

                                                                Command_code[n – 1:0] Format
                     Command
                                                 n = 40 for UltraScale and n = 44 for UltraScale+ Devices

        Software Reset                      UltraScale = 1011 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                            UltraScale+ = 1011 xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx xxxx
                                            xxxx
                                            x = Don’t care
                                            Valid when controller in Idle state.


       Directed State Change to Idle
       This command is only effective if the IP is in the Observation or Detect only states. Monitor the
       status_observation and status_detect_only signals before executing this command.

       Error injection Using Linear Frame Addressing
       This command is only effective if the IP is in Idle state. If the IP is not in the Idle state, as
       indicated by the status_* signals being deasserted (Low), use the Directed State Change to Idle
       command to transition the IP to the Idle state. In the Idle state, this command can be executed.

       For additional guidance on how to use error injection to test a design, see Appendix F: Error
       Injection Guidance.

       Software Reset
       This command is only effective if the IP is in Idle state. If the IP is not in the Idle state, as
       indicated by the status_* signals being deasserted (Low), use the Directed State Change to Idle
       command to transition the IP to the Idle state. In the Idle state, this command can be executed.

       Directed State Change to Observation
       This command is only effective if the IP is in Idle state. It sends the IP to the Observation state
       to continue the scanning of the configuration memories and soft error detection, correction, and
       classification.

       Directed State Change to Detect Only
       This command is only effective if the IP is in Idle state. If the IP is not in the Idle state, as
       indicated by the status_* signals being deasserted (Low), use Directed State Change to Idle
       command to transition the IP to the Idle state. In the Idle state, this command can be executed.




PG187 (v3.1) July 22, 2026
                                                                                             Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                            73

## p.74

                                                                         Chapter 4: Designing with the Core




       Directed State Change to Diagnostic Scan
       This command is only effective if the IP is in Idle state. If the IP is not in the Idle state, as
       indicated by the status_* signals being deasserted (Low), use Directed State Change to Idle
       command to transition the IP to the Idle state. In the Idle state, this command can be executed.

       Invalid Command Behavior
       When a command is provided with a pulse of command_strobe, the command_busy is
       asserted and later deasserted indicating that the command is processed. However, if the
       command given is invalid, it does not execute; the status signals do not change nor do the
       invalid command be echoed on the Monitor or UART Interfaces.

       Switching Behavior
       The signals in the Command Interface are received by a sequential logic process in controllers
       using the strobe to enable an Input register. The timing requirements shown in the following
       figure must be observed to ensure successful data capture. The command_strobe is
       synchronous to the icap_clk and has to be a one clock cycle pulse for each command issued.

                            Figure 15: Command Interface Switching Behavior




       If an error is injected into a frame that is masked or beyond the supported address range for a
       device or SEU coverage, the error injection command is ignored and no error is detected in the
       Observation state.

       System-Level Requirements
       There is no system-level requirements for this interface.


       Monitor Interface
       The Monitor Interface provides a mechanism to interact with the controller that also provides
       a comprehensive view into the controller behavior and current state. This interface supports
       commands and information that is a superset of the Command and Status Interface combined.

       The controller is designed to read commands and write status information to this interface as
       ASCII strings. See Monitor Interface for the port list and definition of this interface.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     74

## p.75

                                                                                  Chapter 4: Designing with the Core




       Although you can use the Status Interface to monitor the state, state transitions, and errors
       detected by the IP, the Monitor Interface provides more detailed insight of the IP state and
       information of the errors encountered by the IP (including the configuration frame address). For a
       list of state and state transitions of the controller, see Status Interface.

       For detect features like Detect only and Diagnostic Scan, any information about the errors that
       the IP encountered is only provided through the Monitor Interface. Hence if these features are
       used, the error information must be captured from this interface.

       With the addition to the directed state changes and error injection commands, this interface also
       provides the mechanism to query the content of Configuration registers and frames, translate
       physical configuration frame addresses to linear frame addresses (and vice-versa), and the ability
       to read the external memory connected to the design. See Table 26: Idle State – Available
       Commandsto compare the commands available on the Command and Monitor Interfaces,
       respectively.

       For a detailed description of the Monitor Interface signaling, see Appendix I: Monitor Interface
       Signaling and Protocol.

       There are three main use cases for this interface:

       • Monitoring and debug
       • Testing the controller and user design
       • Interactive soft error mitigation

       The following section describes these use cases.

       Monitoring and Debug
             RECOMMENDED: This interface provides the most insight into the IP state and behavior. AMD
             recommends that at the minimum, connect this interface to a FIFO to store the output of the interface
             because it provides information that is crucial to the understanding of what is taking place in your design
             and often necessary if you submit a support case to AMD technical support.

       The size of the FIFO varies based on the intent of the FIFO. If the goal is to use the FIFO data for
       debugging purposes and it is not periodically retrieved, AMD recommends that the FIFO should
       at least be able to capture a full initialization report and two full error reports. This requires at the
       minimum a FIFO that is 512 × 8 in size.

       If the Diagnostic Scan feature is used, the Monitor Interface provides not only the means to
       command the IP to perform these scans but also a means to record the type and location of
       errors if any errors are found. In this use case, the size of the FIFO needs to accommodate N
       additional error reports where N is the number of the error reports desired to be collected before
       taking any mitigation action.




PG187 (v3.1) July 22, 2026
                                                                                              Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                 75

## p.76

                                                                          Chapter 4: Designing with the Core




       If this information is received periodically, the size of the FIFO depends on how often data is
       retrieved.

       In this use case, tie off the inputs of the interface in the following manner to disable any write
       commands to the controller:

        monitor_txfull = 0 or to the FIFO full flag
        monitor_rxdata = to all 0s
        monitor_rxempty = 1

       See the following figure for a block diagram example of how to connect the Monitor TX Interface
       to a FIFO for monitoring and debugging.

                             Figure 16: Connecting Monitor TX Interface to a FIFO

                                                                                                   ERROR


                   monitor_txdata[7:0]                        DIN                DOUT              DATA[7:0]
                     monitor_txwrite                          WREN                RDEN             RDEN
                        monitor_txfull                        FULL
                   monitor_rxdata[7:0]    “0000000”                   FIFO18E1
                       monitor_rxread      Not connected
                     monitor_rxempty       ‘1'
                                                                                 EMPTY             INTERRUPT
              SEM Controller                                  WRCLK              RDCLK

                                                                                                    X25735-091321




       The monitor port provides more details of the errors it detects including its address location
       and timestamp. This additional error information is useful to log the SEU events that occur in a
       system.

       Testing Controller and User Design
       As a convenience, the system-level example design provides a UART helper block to connect
       to the Monitor Interface to ease integration of this interface to a processor block. The UART
       Interface can be used to receive status information from the IP, send commands to inject errors
       to the IP, and confirm that the error injected is detected and corrected by the IP.

       Interactive Soft Error Mitigation
       Beyond monitoring and testing, the Monitor Interface can also be used to implement an
       interactive soft error mitigation solution that is custom to the design needs. The Monitor
       Interface can be used to log any soft errors detected by the controller and take action based
       on the type of errors that occur rather than relying on the built-in IP feature (that is, Mitigation
       modes to perform correction).




PG187 (v3.1) July 22, 2026
                                                                                         Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                              76

## p.77

                                                                             Chapter 4: Designing with the Core




       For example, you can choose to only log errors as a soft error mitigation strategy but only
       perform device reconfiguration after approximately 10 errors have accumulated.

       One method to implement this is by configuring the SEM controller in Emulation mode and
       issuing different types of error detection commands (Detect only or Diagnostic Scan) through the
       Monitor Interface. You can command the SEM controller to perform Detect only scan right after
       it completes initialization. After an error is detected and reported, the IP transitions to the Idle
       state. Now, you can periodically (for example, once a day) perform a Diagnostic Scan to track and
       log the number of accumulated errors. After it reaches 10 errors, the system can halt, reconfigure
       the device, and restart. You can also achieve the same strategy by configuring the SEM controller
       in Detect mode and issuing Diagnostic Scan commands after the first error is detected.

       Note: AMD does not guarantee the functionality of the device if soft errors are left to accumulate and the
       device is not reconfigured to its original state.

       The following section discusses the UART Interface behavior.


       UART Interface
       The UART Interface is a UART helper block that serializes and de-serializes the byte-
       stream ASCII codes used by the Monitor Interface. The helper block uses a standard serial
       communication protocol and is compatible to a standard RS-232 port, or to USB through a
       USB-to-UART bridge. For more information, see UART Interface.

       The following section describes the different messages and commands available on this interface.

       UART Interface Messages
       The UART Interface messages define what messages you can expect from the controller through
       the Monitor Interface. This message set is intended to offer a superset of the “reporting”
       available from the Status Interface.

       Initialization Report
       As the controller performs the initialization sequence, it generates the initialization report. This
       report contains diagnostic information and is generated when the controller first starts and at
       subsequent software resets.

        SEM_ULTRA_V3_1 Name and version
        SC 01 State transition to Initialization state
        FS {2 digit hex value} Core Configuration Information
        AF {2 digit hex value} Additional Core Configuration Information
        ICAP OK Status: ICAP Available
        RDBK OK Status: Readback Active
        INIT OK Status: Completed Setup
        SC {00, 02, 20} State transition to Idle, Observation, or Detect only state




PG187 (v3.1) July 22, 2026
                                                                                        Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                          77

## p.78

                                                                              Chapter 4: Designing with the Core




       Command Prompt
       The command prompt issued by the controller is one of three characters, depending on the
       controller state. If the controller is in the Observation state (the default state after initialization
       completes for all mitigation modes) the prompt issued is O>.

       If the controller is in the Idle state (the default state after initialization for Monitoring only or
       Emulation mode), the prompt issued is I>. If the controller is in the Detect only state, the prompt
       issued is D> (the default state after initialization for Detect and Testing or Detect only mode).

       State Change Report
       Any time the controller changes state, the controller also issues a state change report. The report
       is a single line with the following format:

        SC {2-digit hex value}

       The 2-digit hex value is the representation of the Status Interface outputs.

       Table 28: State Change Report Decoding

                          Report String                                          State Name
        SC 00                                               Idle
        SC 01                                               Initialization
        SC 02                                               Observation
        SC 04                                               Correction
        SC 20                                               Detect only
        SC 40                                               Diagnostic scan
        SC 08                                               Classification
        SC 10                                               Injection
        SC 9F                                               Fatal Error


       Entry into the Fatal Error state can occur at any time, even without an explicit state change
       report. Upon entering this state, the controller might or might not issue the following fatal error
       message:

        HLT

       Flag Change Report
       Any time the controller changes flags, the controller also issues a flag change report. The report
       is a single line with the following format:

        FC {2-digit hex value}

       The 2-digit hex value is the representation of the Status Interface outputs.




PG187 (v3.1) July 22, 2026
                                                                                        Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                           78

## p.79

                                                                            Chapter 4: Designing with the Core




       Table 29: Flag Change Report Decoding

                          Report String                                       Condition Name
        FC 00                                             Correctable, Non-Essential
        FC 20                                             Uncorrectable, Non-Essential
        FC 40                                             Correctable, Essential
        FC 60                                             Uncorrectable, Essential


       The flag change report is not generated when the IP is in Diagnostic Scan state.

       Error Detection Report – Mitigation Modes (Correction Enabled)
       Upon detection of an error condition, the controller corrects the error as quickly as possible.
       Therefore, the report information is actually generated after the correction has taken place,
       assuming it is possible to correct the error. The following scenarios exist:

       Diagnosis: CRC error only [cannot identify location or number of bits in error]

        RI XX Reserved information
        SC 04 State Transition to Correction state
        CRC CRC error detected
        TS {8-digit hex value} Timestamp

       Diagnosis: ECC-based error – Uncorrectable

        RI XX Reserved information
        SC 04 State Transition to Correction state
        ECC ECC Error Detected
        TS {8-digit hex value} Timestamp
        PA {n-digit hex value} PFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.
        LA {n-digit hex value} LFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.

       The Detection Report PA includes both the SLR number and PFA address. The PA is formatted
       to match the PFA error injection command format without the Word and Bit fields. For more
       information, see “Error Injection Using PFA” in Table 36: Additional UART Commands for Error
       Injection.

        UltraScale PA = 0sst trrr rrrc cccc cccc cmmm mmmm
        UltraScale+ PA = 00ss 0ttt rrrr rrcc cccc cccc mmmm mmmm

       The Detection Report LA includes both the SLR and LFA address. The LA is formatted to match
       the LFA error injection command format without the Word and Bit fields and with the most
       significant nibble zeroed out. For more information, see “Error Injection Using LFA” in UART
       Interface Commands.

        UltraScale = 0000 0000 0ssL LLLL LLLL LLLL LLLL
        UltraScale+ = 0000 0000 0000 ssLL LLLL LLLL LLLL LLLL




PG187 (v3.1) July 22, 2026
                                                                                         Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     79

## p.80

                                                                         Chapter 4: Designing with the Core




       Diagnosis: ECC-based error – Correctable

        RI XX Reserved information
        SC 04 State Transition to Correction state
        ECC ECC error detected
        TS {8-digit hex value} Timestamp
        PA {n-digit hex value} PFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.
        LA {n-digit hex value} LFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.

       The Detection Report PA includes both the SLR number and PFA address. The PA is formatted
       to match the PFA error injection command format without the Word and Bit fields. For more
       information, see “Error Injection Using PFA” in Table 36: Additional UART Commands for Error
       Injection.

        UltraScale PA = 0sst trrr rrrc cccc cccc cmmm mmmm
        UltraScale+ PA = 00ss 0ttt rrrr rrcc cccc cccc mmmm mmmm

       The Detection Report LA includes both the SLR and LFA address. The LA is formatted to match
       the LFA error injection command format without the Word and Bit fields and with the most
       significant nibble zeroed out. For more information, see “Error Injection Using LFA” in UART
       Interface Commands.

        UltraScale = 0000 0000 0ssL LLLL LLLL LLLL LLLL
        UltraScale+ = 0000 0000 0000 ssLL LLLL LLLL LLLL LLLL

       Diagnosis: Auxiliary-based error (error detected from auxiliary input). Auxiliary error is reported
       when the controller is Correction state.

        RI XX Reserved information
        SC 04 State Transition to Correction state
        AUX AUX Error
        TS {8-digit hex value} Timestamp

       Diagnosis: ECC-based ROM error – Correctable. As stated, the majority of the block RAMs used
       in the SEM controller are protected using ECC. If a correctable error (single-bit error) is detected
       by this logic, the following error message is reported. This error is reported when the controller is
       in the Correction state.

       When this error is detected, the actual data read from the block RAM does not contain the
       error because the block RAM automatically corrects the read output of a single-bit ECC error. To
       avoid accumulation of errors in that memory space, the corrected data is re-written to the same
       address.

        RI XX Reserved information
        SC 04 State Transition to Correction state
        ROM
        TS (8-digit hex value) Timestamp




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       80

## p.81

                                                                         Chapter 4: Designing with the Core




       Error Detection Report – Detect Only
       When the controller is in the Detect only state, it reports any detected error. After the error
       detection report completes, the controller transitions to the Idle state. The following scenarios
       exist:

       Diagnosis: CRC error only [cannot identify location or number of bits in error]

        RI XX Reserved information
        CRC CRC error detected
        TS (8-digit hex value) Timestamp

       Diagnosis: ECC-based error – Uncorrectable

        RI XX Reserved Information
        ECC ECC error detected
        TS {8-digit hex value} Timestamp
        PA {n-digit hex value} PFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.
        LA {n-digit hex value} LFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.

       The Detection Report PA includes both the SLR number and PFA address. The PA is formatted
       to match the PFA error injection command format without the Word and Bit fields. For more
       information, see “Error Injection Using PFA” in Table 36: Additional UART Commands for Error
       Injection.

        UltraScale PA = 0sst trrr rrrc cccc cccc cmmm mmmm
        UltraScale+ PA = 00ss 0ttt rrrr rrcc cccc cccc mmmm mmmm

       The Detection Report LA includes both the SLR and LFA address. The LA is formatted to match
       the LFA error injection command format without the Word and Bit fields and with the most
       significant nibble zeroed out. For more information, see “Error Injection Using LFA” in Table
       30: UART Interface Commands.

        UltraScale = 0000 0000 0ssL LLLL LLLL LLLL LLLL
        UltraScale+ = 0000 0000 0000 ssLL LLLL LLLL LLLL LLLL

       Diagnosis: ECC-based error – Correctable

        RI XX Reserved Information
        ECC ECC error detected
        TS {8-digit hex value} Timestamp
        PA {n-digit hex value} PFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.
        LA {n-digit hex value} LFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.
        WD {2-digit hex value} BT {2-digit hex value} Word and Bit of the Detected
        Error




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     81

## p.82

                                                                         Chapter 4: Designing with the Core




       The Detection Report PA includes both the SLR number and PFA address. The PA is formatted
       to match the PFA error injection command format without the Word and Bit fields. For more
       information, see “Error Injection Using PFA” in Table 36: Additional UART Commands for Error
       Injection.

        UltraScale PA = 0sst trrr rrrc cccc cccc cmmm mmmm
        UltraScale+ PA = 00ss 0ttt rrrr rrcc cccc cccc mmmm mmmm

       The Detection Report LA includes both the SLR and LFA address. The LA is formatted to match
       the LFA error injection command format without the Word and Bit fields and with the most
       significant nibble zeroed out. For more information, see “Error Injection Using LFA” in Table
       36: Additional UART Commands for Error Injection.

        UltraScale = 0000 0000 0ssL LLLL LLLL LLLL LLLL
        UltraScale+ = 0000 0000 0000 ssLL LLLL LLLL LLLL LLLL

       For the case of correctable ECC errors, the controller reports all word and bit locations in which
       errors were detected. It reports a maximum of four errors within a single frame.

       Diagnosis: Auxiliary-based error (error detected from auxiliary input).

        RI XX Reserved Information
        AUX AUX error
        TS {8-digit hex value} Timestamp

       Diagnosis: ECC-based ROM error – Correctable. As stated, the majority of the block RAMs used
       in the SEM controller are protected using ECC. If a correctable error (single-bit error) is detected
       by this logic, the following error message is reported.

       When this error is detected, the actual data read from the block RAM does not contain the error
       because the block RAM automatically corrects the read output of the single-bit ECC error. To
       avoid accumulation of errors in that memory space, the corrected data is then re-written into the
       same address space.

        RI XX Reserved information
        ROM
        TS (8-digit hex value) Timestamp

       Error Detection Report – Diagnostic Scan
       When the controller is in the Diagnostic Scan state, the controller reports errors immediately
       after detection of the error condition. After detecting an error, the controller interrupts the scan
       to report the error through the Monitor Interface. The controller does not resume the scan until
       all errors in the current frame are reported. Hence, it is important that when this feature is
       executing, there is not any unnecessary back-pressure occurring on the Monitor Interface. The
       following scenarios exist:




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    82

## p.83

                                                                         Chapter 4: Designing with the Core




       Diagnosis: ECC-based error – Uncorrectable [cannot identify location or number of bits in error]

        RI XX Reserved Information
        ECC ECC error detected
        TS {8-digit hex value} Timestamp
        PA {n-digit hex value} PFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.
        LA {n-digit hex value} LFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.

       The Detection Report PA includes both the SLR number and PFA address. The PA is formatted
       to match the PFA error injection command format without the Word and Bit fields. For more
       information, see “Error Injection Using PFA” in Table 36: Additional UART Commands for Error
       Injection.

        UltraScale PA = 0sst trrr rrrc cccc cccc cmmm mmmm
        UltraScale+ PA = 00ss 0ttt rrrr rrcc cccc cccc
        mmmm mmmm

       The Detection Report LA includes both the SLR and LFA address. The LA is formatted to match
       the LFA error injection command format without the Word and Bit fields and with the most
       significant nibble zeroed out. For more information, see “Error Injection Using LFA” in Table
       30: UART Interface Commands.

        UltraScale = 0000 0000 0ssL LLLL LLLL LLLL LLLL
        UltraScale+ = 0000 0000 0000 ssLL LLLL LLLL LLLL LLLL

       Diagnosis: ECC-based error – Correctable

        RI XX Reserved Information
        ECC ECC error detected
        TS {8-digit hex value} Timestamp
        PA {n-digit hex value} PFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.
        LA {n-digit hex value} LFA of Detected Error. n = 7 for UltraScale and 8
        for UltraScale+.
        WD {2-digit hex value} BT {2-digit hex value} Word and Bit of the Detected
        Error

       The Detection Report PA includes both the SLR number and PFA address. The PA is formatted
       to match the PFA error injection command format without the Word and Bit fields. For more
       information, see “Error Injection Using PFA” in Table 36: Additional UART Commands for Error
       Injection.

        UltraScale PA = 0sst trrr rrrc cccc cccc cmmm mmmm
        UltraScale+ PA = 00ss 0ttt rrrr rrcc cccc cccc mmmm mmmm




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                  83

## p.84

                                                                          Chapter 4: Designing with the Core




       The Detection Report LA includes both the SLR and LFA address. The LA is formatted to match
       the LFA error injection command format without the Word and Bit fields and with the most
       significant nibble zeroed out. For more information, see “Error Injection Using LFA” in Table
       30: UART Interface Commands.

        UltraScale = 0000 0000 0ssL LLLL LLLL LLLL LLLL
        UltraScale+ = 0000 0000 0000 ssLL LLLL LLLL LLLL LLLL

       For the case of correctable errors, the controller lists out all the word and bits (up to four for a
       single frame) of all the errors it detected.

       Error Correction Report – Mitigation Modes Only
       The error correction process varies depending on the controller configuration and the nature of
       what has been detected and what can be corrected.

       The general form of the report for an uncorrectable error:

        COR
        END

       Followed by:

        FC 20 Bit 5, uncorrectable set (stale essential flag)

       or

        FC 60 Bit 5, uncorrectable set (stale essential flag)

       The general form of the report for a correctable error is:

        COR
        {correction list}
        END

       Followed by:

        FC 00 Bit 5, uncorrectable cleared (stale essential flag)

       or

        FC 40 Bit 5, uncorrectable cleared (stale essential flag)

       The {correction list} is one or more lines providing the word in frame and bit in word of each
       corrected bit. This is the same notation used for the error detection report. Each line of the list is
       formatted as follows:

        WD {2-digit hex value} BT {2-digit hex value}




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        84

## p.85

                                                                          Chapter 4: Designing with the Core




       Error Classification Report (Mitigation Modes Only)
       The error classification process involves looking up each of the errors in a frame to determine if
       any of them are essential. If one or more are identified as essential, the entire event is considered
       essential.

       With error classification enabled, the general form of the report for a correctable, non-essential
       event is:

        SC 08
        CLA
        END
        FC 00 Bit 6, essential is cleared

       With error classification enabled, the general form of the report for a correctable, essential event
       is:

        SC 08
        CLA
        {classification list}
        END
        FC 40 Bit 6, essential is set

       The {classification list} is one or more lines providing the word in frame and bit in word of each
       essential bit. This is the same notation used for the error detection report. Each line of the list is
       formatted as follows:

        WD {2-digit hex value} BT {2-digit hex value}

       With error classification disabled, no detailed classification list is generated. All errors must be
       considered essential because the controller has no basis to indicate otherwise. The general form
       of the report for a correctable event is:

        SC 08
        FC 40 Bit 6, essential is set

       All uncorrectable errors must be considered essential because the controller has no basis to
       indicate otherwise. The general form of the report for an uncorrectable event is:

        SC 08
        FC 60 Bit 6, essential is set

       Status Report
       A status report provides more information about the controller state. It is a multiple-line report
       that is generated in response to the "S" command, provided the controller is in the Observation,
       Detect only, or Idle states.




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                      85

## p.86

                                                                           Chapter 4: Designing with the Core




       The length of the status report varies depending on what state the IP is in. When the core is in
       Idle state, a complete status report is given. An abbreviated report is given in the Observation
       and Detect only states. The non-SSI device status report during Idle state has the following
       format:

        SN {2-digit hex value} SLR Number
        SC {2-digit hex value} Current State
        FC {2-digit hex value} Current Flags
        RI {2-digit hex value} Reserved information
        MF {8-digit hex value} Maximum Linear Frame Count
        TS {8-digit hex value} Timestamp
        TB {8-digit hex value} Table Base (valid when error classification is
        enabled; otherwise X's)
        CB {8-digit hex value} Classification Base (valid when error classification
        is enabled; otherwise X's)
        CL {3-digit hex value} Classification Level

       The non-SSI device status report during the Observation and Detect only states omits the
       Maximum Linear Frame Count (MF), Timestamp (TS), Table Base (TB), Classification Base (CB),
       and Classification Level (CL).

       The Classification Level value is dependent on whether the classification feature is enabled. If the
       feature is enabled, the CL value is "02" or two levels of classification. If it is disabled, the CL value
       is "01" or one level of classification (all errors are classified as essential).

       The SSI device status report is similar to the non-SSI device status report, but with a sub-report
       per SLR. The sub-reports are sorted by hardware SLR number.

       For example, a device with three SLRs generates a report in this format:

        SN 00 SLR Number
        SC {2-digit hex value} Current State
        FC {2-digit hex value} Current Flags
        RI {2-digit hex value} Reserved information
        MF {8-digit hex value} Maximum Linear Frame Count
        TS {8-digit hex value} Timestamp
        TB {8-digit hex value} Table Base (valid when classification is enabled;
        otherwise X's)
        CB {8-digit hex value} Classification Base (valid when classification is
        enabled; otherwise X's)
        CL {3-digit hex value} Classification Level
        SN 01 SLR Number
        SC {2-digit hex value} Current State
        FC {2-digit hex value} Current Flags
        RI {2-digit hex value} Reserved information
        MF {8-digit hex value} Maximum Linear Frame Count
        TS {8-digit hex value} Timestamp
        TB {8-digit hex value} Table Base (valid when classification is enabled;
        otherwise X's)
        CB {8-digit hex value} Classification Base (valid when classification is
        enabled; otherwise X's)
        CL {3-digit hex value} Classification Level
        SN 02 SLR Number
        SC {2-digit hex value} Current State
        FC {2-digit hex value} Current Flags
        RI {2-digit hex value} Reserved information
        MF {8-digit hex value} Maximum Linear Frame Count



PG187 (v3.1) July 22, 2026
                                                                                      Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       86

## p.87

                                                                                  Chapter 4: Designing with the Core




        TS {8-digit hex value} Timestamp
        TB {8-digit hex value} Table Base (valid when classification is enabled;
        otherwise X's)
        CB {8-digit hex value} Classification Base (valid when classification is
        enabled; otherwise X's)
        CL {3-digit hex value} Classification Level

       For UltraScale+ SSI device status report, there is only one controller. Therefore, the State
       Change, Flag Change, and Classification Level information are identical across all SLRs.

       UART Interface Commands
       The UART Interface commands define what you can send to the controller through the Monitor
       Interface. This command set is intended to offer a superset of the “command capability” available
       from the Command Interface.

       Note: All UART interface commands must be entered in capital letters.

       Table 30: UART Interface Commands

                        Command                                            UART Command Set
        Directed State Changes                    “O” = Enter Observation. Valid in Idle state and for mitigation modes
                                                  only.
                                                  “I” = Enter Idle. Valid in Observation and Detect only states.
                                                  "D" = Enter Detect only. Valid in Idle state.
                                                  "U" = Enter Diagnostic Scan. Valid in Idle state.
        Status Report                             “S”
                                                  Valid in Idle and Observation states.




PG187 (v3.1) July 22, 2026
                                                                                                  Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                    87

## p.88

                                                                                 Chapter 4: Designing with the Core




       Table 30: UART Interface Commands (cont'd)

                         Command                                          UART Command Set
        Error Injection Using LFA               “N {n-digit hex value}”
                                                n = 10 for UltraScale and n = 11 for UltraScale+.
                                                UltraScale = 1100 0000 0ssL LLLL LLLL LLLL LLLL wwww wwwb
                                                bbbb
                                                UltraScale+ = 1100 0000 0000 ssLL LLLL LLLL LLLL LLLL wwww
                                                wwwb bbbb


                                                Table 30: UART Interface Commands

                                                            Binary Value                            Equals to
                                                 ss                                    Hardware slr number (2-bit)
                                                                                       Valid range: 0..3
                                                 LLLLLLLLLLLLLLLLL                     Linear frame address (17-bit for
                                                 or                                    UltraScale or 18-bit for
                                                 LLLLLLLLLLLLLLLLLL                    UltraScale+)
                                                                                       Valid range: 0..Max Frame – 2
                                                 wwwwwww                               Word address (7-bit)
                                                                                       UltraScale, valid range: 0..122
                                                                                       Other, valid range: 0..92
                                                 bbbbb                                 Bit address (5-bit)
                                                                                       Valid range: 0..31


                                                Valid in Idle state. Valid for Mitigation and Testing, Detect and Testing,
                                                or Emulation modes only. For additional guidance on how to use error
                                                injection to test a design, see Appendix F: Error Injection Guidance.
        Configuration Frame Reads               “Q {n-digit hex value}”
        (Query command)                         n-digit hex value can be either the PFA or LFA address format used in the
                                                error injection command.

                                                •     The word and bit fields of the frame address are ignored. The
                                                      command always returns the entire contents of a frame.

                                                n = 10 for UltraScale and n = 11 for UltraScale+.
                                                Valid in Idle state.
        Configuration Register Reads            “P {2-digit hex value}”
        (Peek command)                          Binary value = 0ssr rrrr
                                                See Configuration Register Reads (Peek Command).
                                                Valid in Idle state.
        External Memory Reads                   “X {8-digit hex value)”
        (Xmem command)                          8-digit hex value is the address used to read a byte from the external
                                                memory.
                                                Valid in Idle state when Error Classification is available.
        Software Reset                          “R xx ”
                                                xx = Don’t care
                                                Valid in Idle state.
        Frame Address Translation               “T {n-digit hex value}”
        LFA <-> PFA                             n-digit hex value can be either the PFA or LFA address format used in the
        (Translate command)                     error injection command. n = 10 for UltraScale and n = 11 for UltraScale+.
                                                Valid in Idle state.




PG187 (v3.1) July 22, 2026
                                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                       88

## p.89

                                                                                    Chapter 4: Designing with the Core




       Directed State Changes
       The controller can be moved between Observation, Idle, Detect only, and Diagnostic Scan states
       by a directed state change; "O," "I," "D," and "U" commands respectively.

       Configuration Frame Reads (Query Command)
       The Configuration Frame Read command is used to read the contents of Configuration Frames.
       The hex value supplied with this command represents the same address value used for error
       injections in UART Interface Commands. The format of this command is:

        Q {n-digit hex value}

       n = 10 for UltraScale and n = 11 for UltraScale+.

       Note: The word and bit fields for the frame address are ignored. The command always returns the entire
       contents of a frame.

       After execution of the UltraScale device Query command, the controller returns 123 lines (word
       0 first; word 122 last) of hexadecimal data (31:0). The data might or might not be all zeros as
       shown:

        I> Q C000000000
        00000000
        00000000
        00000000
        ...
        00000000
        00000000
        00000000
        I>

       After execution of the UltraScale+ device Query command, the controller returns 93 lines (word
       0 first; word 92 last) of hexadecimal data (31:0). The data might or might not be all zeros as
       shown:

        I> Q C0000000000
        00000000
        00000000
        00000000
        ...
        00000000
        00000000
        00000000
        I>

       The ability to read the configuration memory content is especially useful to debug the behavior
       of the IP when error injections are performed.

             RECOMMENDED: AMD recommends reading the configuration memory content before and after
             injecting errors. This is to confirm that the error injection is successful in altering the configuration memory
             and whether the IP detects and corrects the error injected.




PG187 (v3.1) July 22, 2026
                                                                                                Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                    89

## p.90

                                                                              Chapter 4: Designing with the Core




       Configuration Register Reads (Peek Command)

       The Configuration Register Read command reads certain configuration registers and reports its
       content. The format of the command is:

        P {2-digit hex value}

       The following table lists all the registers from which the SEM controller supports reads.

       Table 31: Configuration Registers Readable Through Peek Command

                               Name                                                 Address
                                CRC                                                   00000
                                FAR                                                   00001
                                CMD                                                   00100
                                CTL0                                                  00101
                               MASK                                                   00110
                                STAT                                                  00111
                               COR0                                                   01001
                              IDCODE                                                  01100
                                AXSS                                                  01101
                               COR1                                                   01110
                              WBSTAR                                                  10000
                               TIMER                                                  10001
                              BOOTSTS                                                 10110


       After execution of the Peek command, the controller returns data in the hexadecimal format as
       shown:

        I> P 00
        20BD8EDE
        I>

       UltraScale and UltraScale+ devices share the same format for the command and the returned
       data.

       Note: The CRC register is reset to 0 during the bit stream load, error injection, or frame read. When read
       through the peak command, the CRC reads out a constant value with UltraScale and UltraScale+.

       For more information on this register, see the UltraScale Architecture Configuration User Guide
       (UG570). For Spartan UltraScale+ FPGA, see the Spartan UltraScale+ FPGAs Configuration User
       Guide (UG860).




PG187 (v3.1) July 22, 2026
                                                                                         Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                              90

## p.91

                                                                         Chapter 4: Designing with the Core




       External Memory Reads (Xmem Command)

       The External Memory Read command is used to read the contents of an external memory. One
       byte of data is returned for each address read. The format of this command is:

        X {8-digit hex value}

       After execution of the External Memory read command, the controller returns data in the
       hexadecimal format as shown:

        I> X 00000000
        94
        I>

       UltraScale and UltraScale+ devices share the same format for the command and the returned
       data.

       Error Injection
       “N” command is used to perform an error injection by LFA. The controller only accepts this
       command when in the Idle state. The format of the command is:

        N {n-digit hex value}

       n = 10 for UltraScale and n = 11 for UltraScale+.

       Issuing this command is analogous to presenting an error injection command on the Command
       Interface. The hex value supplied with this command is documented in Table 30: UART Interface
       Commands. For additional guidance on how to use error injection to test a design, see Appendix
       F: Error Injection Guidance. Also, examples are provided in Appendix D: Using an Evaluation
       Board to Demonstrate SEM Controller Behavior.

       Status Report
       “S” command is used to request a status report from the controller. The status report format is
       detailed in the previous section which describes status messages generated by the controller.
       The controller accepts this command when in Idle or Observation states.

       Frame Address Translation (Translate Command)
       This command is a useful debugging command to translate LFA addresses to PFA addresses and
       vice-versa. The hex value supplied with this command represents the same value used for error
       injections in Status Report. The format of the command is:

        T {n-digit hex value}

       n = 10 for UltraScale and n = 11 for UltraScale+.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                   91

## p.92

                                                                         Chapter 4: Designing with the Core




       After execution of the UltraScale device Translate command, the controller returns data in the
       hexadecimal format as shown:

        I> T C000000000
        0000000000
        I>

       Software Reset
       "R" command is used to perform a software reset. The controller only accepts this command
       when in the Idle state. The format of the command is:

        R {2-digit hex value}

       For details on issuing this command, see Status Report.

       The controller transmits an initialization report if the command is successful. See the previous
       section.

       Invalid Command Behavior
       When an invalid command is given, it does not execute; the status signals do not change nor
       do the command be echoed back. Incomplete commands or partial commands that do not have
       complete or correct arguments are echoed back but not executed by the controller.

       Switching Behavior
       The Monitor Interface consists of two signals implementing an RS-232 protocol compatible, full
       duplex serial port for exchange of commands and status. The following configuration is used:

       • Baud: 115200

       • Settings: 8-N-1

       • Flow Control: None

       • Terminal Setup: VT100

       • TX Newline: CR (Terminal transmits CR [0x0D] as end of line)

       • RX Newline: CR+LF (Terminal receives CR [0x0D] as end of line, and expands to CR+LF [0x0D,
         0x0A])

       • Local Echo: NO

       Any external device connected to the UART Interface must support this configuration. The
       following figure shows the switching behavior, and is representative of both transmit and receive.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    92

## p.93

                                                                                   Chapter 4: Designing with the Core




                                 Figure 17: UART Interface Switching Characteristics
                       uart_tx
                                             start   d0   d1   d2   d3   d4   d5    d6   d7   stop
                       uart_rx



       Transmit and receive timing is derived from a 16x bit rate enable signal which is created inside
       the system-level example design using a counter. The behavior of this counter is to start counting
       from zero, up to and including a terminal count (a condition detected and used to synchronously
       reset the counter). The terminal count output is also supplied to transmit and receive processes
       as a time base.

       From a compatibility perspective, the advantages of 115,200 baud are that it is a standard bit
       rate, and it is also realizable with a broad range of input clock frequencies. It is used in the
       system-level design example for these reasons.

       From a practical perspective, the baud rate should be selected to meet the desired
       communication performance (both data rate and latency). This performance can throttle the
       controller. For this reason, use of a high bit rate is strongly encouraged. A wide variety of other
       bit rates are possible, including standard bit rates: 9,600, 230,400, 460,800, and 921,600 baud.

       In the UART helper block system-level example design module, the parameter V_ENABLETIME
       sets the communication bit rate. The value for V_ENABLETIME is calculated using:

                                             Equation 11: V_Enable Time




       A rounding error as great as ±0.5 can result from the computation of V_ENABLETIME. This error
       produces a bit rate that is slightly different than the nominal bit rate. A difference of 2% between
       RS-232 devices is considered acceptable, which suggests a bit rate tolerance of ±1% for each
       device.

       Example: The input clock is 66 MHz, and the desired bit rate is 115,200 baud.

                                        Equation 12: V_Enable Time Example




       The actual bit rate that results is approximately 114583 baud, which deviates -0.54% from the
       nominal bit rate of 115,200 baud. This is acceptable because the difference is within ±1%.

       When exploring bit rates, if the difference from nominal exceeds the ±1% tolerance, select
       another combination of bit rate and input clock frequency that yields less error. No additional
       switching characteristics are specified.




PG187 (v3.1) July 22, 2026
                                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                            93

## p.94

                                                                                   Chapter 4: Designing with the Core




             TIP: The UART helper block system-level example design module that is provided targets a baud rate of
             115,200 baud. For most clock frequencies, the resulting actual bit rate does not deviate more than ±1%,
             but in lower clock frequencies, it might be larger than the given guidance. In this condition, a different baud
             rate and input clock frequency should be selected.

       Electrically, the I/O pins used by the UART Interface use LVCMOS signaling, which is suitable
       for interfacing with other devices. No specific I/O mode is required. When full electrical
       compatibility with RS-232 is desired, an external level translator must be used.

       System-Level Requirements
       No further system-level requirements are required beyond what has been discussed.


       Fetch Interface
       The Fetch Interface provides a mechanism for the controller to request data from an external
       source. This interface is only present when the error classification feature is enabled. See Fetch
       Interface for the port list and definition of this interface.

       Per the description in Fetch Interface, the fetch_tbladdr input is used to specify the starting
       address of the controller data table in the external memory source. See the following figure for a
       visual explanation.




PG187 (v3.1) July 22, 2026
                                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                   94

## p.95

                                                                              Chapter 4: Designing with the Core




                                        Figure 18: fetch_tbladdr Input Diagram


                   Memory Addr      x                                                                            0

                            y-1                            SPI Flash Memory
                            y-2
                             .
                             .




                            CB2                                               First byte for EB data for SLR 2




                            CB1                                               First byte for EB data for SLR 1




                             CB0                                              First byte for EB data for SLR 0




                                .
                                .
                                .
                               2
                               1
               Fetch_tbladdr = 0
                                                                CB2[31:0]      CB1[31:0]          CB0[31:0]

                                                                                                           X25736-091321




       The controller expects that the lowest 31 bits of the fetch_tbladdr (TB) address to contain
       the classification base (CB0 ) pointer to the address that contain the first byte of the essential
       bits data for SLR0. If the targeted device is a multi-SLR device, the following 32 bits of the
       fetch_tbladdr contain the classification base (CB1 ) pointer to the address that contains the
       first byte of the essential bits data for SLR1, and so forth. If this is a monolithic device, only one
       classification base pointer is required.

       The ability to define fetch_tbladdr (TB) and the classification base pointer (CBn ) enables you
       to use the SPI flash memory to store other data and organize the content of the memory as they
       need to.




PG187 (v3.1) July 22, 2026
                                                                                            Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                     95

## p.96

                                                                         Chapter 4: Designing with the Core




       To verify that correct TB and CB values are used by the controller, these values are echoed as
       part of the status report that can be performed through the Monitor Interface. See Status Report.

       the delivered makedata.tcl script (generates SPI flash programming file) assumes the
       fetch_tbladdr value is zero and needs to be modified if the TB and CB values needs to
       be customized. Ultimately, it is your responsibility to define and organize the data that the SEM
       controller requires (the classification base pointer and the essential bits data) to the appropriate
       address space if the TB and CB values are changed.

       As a convenience, the system-level example design provides an example SPI flash master helper
       block to connect to the Fetch Interface to retrieve the data from an external SPI flash. The
       following section discusses the behavior of the SPI flash master helper block in the SPI Interface.

       If an interface other than SPI Interface is needed, the SPI flash master helper block can
       be replace with an alternate function. For example, the SPI flash master helper block
       could be replaced with a parallel flash memory controller or other scheme for inter-process
       communication. To enable this customization, a detailed description of the Fetch Interface
       signaling is available in Appendix J: Fetch Interface Signaling and Protocol.


       SPI Interface
       The SPI Interface consists of four signals implementing an SPI bus protocol compatible, full
       duplex serial port. This interface is only present when the Error Classification feature is enabled.
       The implementation of this function requires external storage. The system-level design example
       provides a fixed-function SPI bus master in the SPI flash master helper block to fetch data from
       a single external SPI flash device. The following figure provides the SPI flash density requirement
       for each supported FPGA.

       Table 32: External Storage Requirements

                                                                           Storage Requirements for Error
                                     Device
                                                                                 Classification (Mb)
        UltraScale                                    XCKU035                             128
                                                      XCKU040                             128
                                                      XCKU060                             256
                                                      XCKU085                             512
                                                      XCKU115                             512
                                                      XCVU065                             256
                                                      XCVU080                             256
                                                      XCVU095                             256
                                                      XCVU125                             512
                                                      XCVU160                            1,024
                                                      XCVU190                            1,024
                                                      XCVU4401                           1,024




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    96

## p.97

                                                                         Chapter 4: Designing with the Core




       Table 32: External Storage Requirements (cont'd)

                                                                          Storage Requirements for Error
                                     Device
                                                                                Classification (Mb)
        UltraScale+                                   XCKU3P                             128
                                                      XCKU5P                             128
                                                      XCKU9P                             256
                                                      XCKU11P                            256
                                                      XCKU13P                            256
                                                      XCKU15P                            256
                                                      XCVU3P                             256
                                                      XCVU5P                             512
                                                      XCVU7P                             512
                                                      XCVU9P                             512
                                                      XCVU11P                           1024
                                                      XCVU13P                           1024
                                                      XCVU27P                           1024
                                                      XCVU29P                           1024
                                                      XCVU31P                            256
                                                      XCVU33P                            256
                                                      XCVU35P                            512
                                                      XCVU37P                           1024
                                                      XCVU45P                            512
                                                      XCVU47P                           1024
                                                       XCZU1                             32
                                                       XCZU2                             32
                                                       XCZU3                             32
                                                       XCZU4                             64
                                                       XCZU5                             64
                                                       XCZU6                             256
                                                       XCZU7                             256
                                                       XCZU9                             256
                                                      XCZU11                             256
                                                      XCZU15                             256
                                                      XCZU17                             256
                                                      XCZU19                             256




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                  97

## p.98

                                                                                      Chapter 4: Designing with the Core




       Table 32: External Storage Requirements (cont'd)

                                                                                        Storage Requirements for Error
                                           Device
                                                                                              Classification (Mb)
        UltraScale+ (Continued)                               XCZU21DR                                    256
                                                              XCZU25DR                                    256
                                                              XCZU27DR                                    256
                                                              XCZU28DR                                    256
                                                              XCZU29DR                                    256
                                                              XCZU46DR                                    256
                                                              XCZU47DR                                    256
                                                              XCZU48DR                                    256
                                                              XCZU49DR                                    256
                                                                 U55N                                     512
                                                                 U55C                                    1024
                                                               XCVU57P                                   1024
                                                               XCVU19P                                   1024
                                                               XCVU15P                                   1024
                                                               XCVU23P                                    256
                                                                XCK26                                     64
                                                               XCUX35                                     256
                                                               XCAU25P                                    128
                                                               XCAU20P                                    128
                                                               XCAU15P                                    128
                                                               XCAU7P                                     32
        Spartan UltraScale+                                    XCSU10P                                    16
                                                               XCSU25P                                    16
                                                               XCSU35P                                    16
                                                              X*SU200P                                    32
        Notes:
        1.   XCVU440 requires the use of SPI flash memory devices (for example, the MT25Q devices) that can read seamlessly
             with a single command across any die boundaries.


       The SPI flash master helper block uses the fast read command (0x0B ) and can be configured to
       support one of several different families of SPI flash. The family supported by default depends
       on the external storage requirements shown in the previous table. In the SPI flash master helper
       block system-level example design module, there are three parameters that control the command
       sequence sent to the SPI flash device.

       • B_ISSUE_WREN: Indicates if a write enable command (0x06 ) must be issued prior to any
         other commands that modify the device behavior. Must be set to 1 for N25Q and MT25Q
         devices, but generally set to 0 for other devices.




PG187 (v3.1) July 22, 2026
                                                                                                  Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                        98

## p.99

                                                                           Chapter 4: Designing with the Core




       • B_ISSUE_WVCR: Indicates if a write volatile configuration register command (0x81 ) must be
         issued to explicitly set the fast read dummy cycle count to eight cycles. The state machine
         in the SPI flash master helper block is byte-oriented and expects the fast read dummy cycle
         count to be eight. The volatile configuration register data is overwritten (0x8B ). Must be set
         to 1 for N25Q and MT25Q devices, but generally set to 0 for other devices.

       • B_ISSUE_EN4B: Indicates if an enable 4-byte addressing command (0xB7 ) must be issued to
         explicitly enter the 4-byte addressing mode. Must be set to 1 for devices > 128 Mbits.

       For storage requirements £ 128 Mbits, the SPI flash master helper block supports M25P devices
       by default (B_ISSUE_WREN = 0, B_ISSUE_WVCR = 0, B_ISSUE_EN4B = 0). These devices are not
       capable of 4-byte addressing mode.

       For storage requirements > 128 Mbits, the SPI flash master helper block supports higher-
       density N25Q and MT25Q devices by default (B_ISSUE_WREN = 1, B_ISSUE_WVCR = 1,
       B_ISSUE_EN4B = 1). These devices are capable of 4-byte addressing mode.

       Other supported devices include lower-density N25Q devices for storage requirements £ 128
       Mbits (B_ISSUE_WREN = 1, B_ISSUE_WVCR = 1, B_ISSUE_EN4B = 0) and higher-density MX25
       devices for storage requirements > 128 Mbits (B_ISSUE_WREN = 0, B_ISSUE_WVCR = 0,
       B_ISSUE_EN4B = 1).

       Note: The SPI flash master helper block implementation supports only one SPI flash read command (fast
       read) in SPI Mode 0 (CPOL = 0, CPHA = 0) to a single SPI flash device.

       The following figure shows the connectivity between an FPGA and SPI flash device. Note the
       presence of level translators (marked “LT”). These are required because commonly available SPI
       flash devices use 3.3V I/O, which might not be available depending on the selected FPGA or I/O
       bank voltage.

                   Figure 19: SPI Flash Device Connection, Including Level Translators
                                  FPGA

                                           spi_q       LT
                                                                                SPI Flash
                                           spi_d                            d               q

                                           spi_c       LT                   c

                                         spi_s_n                            s_n



                                                                                       X25737-091321




       The level translators must exhibit low propagation delay to maximize the SPI bus performance.
       The SPI bus performance can potentially affect the maximum frequency of operation of the
       entire system-level design example.




PG187 (v3.1) July 22, 2026
                                                                                            Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                         99

## p.100

                                                                               Chapter 4: Designing with the Core




       Note: Information on the switching behavior, system-level requirements, and example SPI bus timing
       budgets are in Appendix H: SPI Bus Timing Budget.

       When using the error classification feature, the controller requires access to externally stored
       data. This data is created by write_bitstream at the same time the programming file for the
       FPGA is created.

       Any time the FPGA design is changed and a new programming file is created, the additional data
       files used by the controller must also be updated. When the hardware design is updated with the
       new programming file, the externally stored data must also be updated.

             IMPORTANT! Failure to maintain data consistency can result in incorrect classification values being
             reported and leading to wrong mitigation actions being taken. AMD recommends use of an update
             methodology which ensures that the programming file and the additional data files are always
             synchronized.


       Auxiliary Interface
       This interface provides a mechanism to notify the controller of soft error events that take place in
       areas not directly observable to the controller through the scanning of the configuration memory.
       For example, if the design uses the block RAM ECC function, the errors detected by this function
       can be inputs to this interface. Errors notified through this interface are detected when the IP
       is in the Observation and Detect only states and affects both the behavior of the Monitor and
       Status Interfaces. Each reported error should only be pulsed for 1 clock cycle to avoid the same
       error reported multiple times.

       If this interface is not used, tie off the interface inputs to Low.

       Switching Behavior
       The switching characteristics are illustrated in the following figure. In the first section of the
       waveform, a correctable essential error is reported through the Auxiliary Interface causing the
       status_essential signal to be asserted High.

       This causes the IP to report the error to the Monitor Interface in the following manner when in
       the Observation state:

        aux_error_cr_es
         SC 04
         AUX
         TS {8-digit hex value}
         FC 00
         SC 08
         FC 40
         SC 02
        aux_error_cr_ne
         SC 04
         AUX




PG187 (v3.1) July 22, 2026
                                                                                           Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                             100

## p.101

                                                                         Chapter 4: Designing with the Core




         TS {8-digit hex value}
         FC 40
         SC 08
         FC 00
         SC 02

       The IP only reports these errors when it is in the Observation and Detect only states.

       In the second section of the waveform, an uncorrectable error is reported through the Auxiliary
       Interface. This causes the IP to go to Idle, behaving the same way as if an uncorrectable error is
       detected by the controller. The error state is reflected in both the Monitor and Status Interfaces.
       This causes the IP to report the error to the Monitor Interface in the following manner when in
       the Observation state:

        aux_error_uc
         SC 04
         AUX
         TS {8-digit hex value}
         FC 20
         SC 08
         FC 60
         SC 00

                           Figure 20: Switching Behavior for Auxiliary Interface




       System-Level Requirements
       This interface should be used if the SEM controller is used to combine all reporting of soft error
       events in the device and its Status and Monitor Interface is used by the overall system to take
       action on errors. Alternatively, you can create this type of function external to the IP and manage
       the system reaction to these errors independently.




Systems
       Although the Soft Error Mitigation solution can operate autonomously, many applications of
       this solution are used with a system-level supervisory function. The decision to implement
       a system-level supervisory function and the scope of the responsibilities of this function are
       system-specific.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                  101

## p.102

                                                                           Chapter 4: Designing with the Core




       Note: The references below also include system-level recommendations described in each interface.

       The following points illustrate methods by which a system-level supervisory function can monitor
       the Soft Error Mitigation solution.

       • Monitor the Soft Error Mitigation solution to determine if additional system-level actions are
         necessary in response to a soft error event. This action can be as simple as logging each
         soft error event that is detected, or it might involve a more complex determination of the
         appropriate system-level response based on factors such as the classification value of the
         error or whether the error is correctable. Analysis of these and other factors could result
         in system-level actions including, but not limited to, resetting the design, reconfiguring the
         FPGA, or rebooting the system.
          To monitor the Soft Error Mitigation solution event reporting in Mitigation modes, use
          the Status Interface status_correction and status_uncorrectable signals, the
          Status Interface status_classification and status_essential signals, or the UART
          Interface uart_tx signal for error detection, correction, and classification reports.
          To monitor the Soft Error Mitigation solution event reporting in Detect modes, use the Status
          Interface status_uncorrectable, or the UART Interface uart_tx signal for error detect
          reports.
       • Monitor the Soft Error Mitigation solution to confirm it is healthy. As discussed and quantified
         in the Solution Reliability, there is a very small possibility of failure of the Soft Error Mitigation
         solution. Statistically, such failures might occur during any state of the controller:
          • Boot and Initialization States: Monitor the Soft Error Mitigation solution to confirm it
            boots, initializes, and enters the correct state, Observation, Detect only, or Idle state based
            on the selected modes.
             AMD specifies the Soft Error Mitigation solution boots, initialize, and enter the designated
             state within the time specified through Table 5: Maximum Start-up Latency at ICAP FMax
             for UltraScale Devices and Equation 1: Start-Up Latency, provided that the cap_gnt signal
             is asserted, the FPGA configuration logic is available to the Soft Error Mitigation solution
             through the ICAP primitive, and there is no throttling on the Monitor Interface.
             Reasons the Soft Error Mitigation solution could fail to initialize and/or fail to enter the
             correct state are usually design errors (versus soft error events) and include incorrect
             tie-offs of unused ports, incorrect control of the cap_gnt signal, incorrect implementation
             of ICAP sharing, and general unavailability of the FPGA configuration logic to the Soft
             Error Mitigation solution through the ICAP primitive. This last issue can occur for several
             reasons, ranging from use of bitstream options documented to be incompatible with the
             Soft Error Mitigation solution, to the failure of a system-level JTAG controller to properly
             complete and/or clear FPGA configuration instructions issued through JTAG to the FPGA.




PG187 (v3.1) July 22, 2026
                                                                                      Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     102

## p.103

                                                                         Chapter 4: Designing with the Core




             To confirm the solution initializes and enters the correct state, the system-level supervisory
             function can observe the Status Interface status_initialization and relevant
             status_* signals for assertion (see state diagrams Figure 8: Valid State Transition Diagram
             for Mitigation Modes through Figure 10: Valid State Transition Diagram for Other Modes),
             or the UART Interface uart_tx signal for the expected initialization report.
             The CRC Indicator, INIT_B , can be ignored in this state.

       • Observation State (Mitigation Modes): The controller spends virtually all of its time in this
         state. There are at least three methods for monitoring the controller in this state, each
         provides slightly different information about the health of the controller:

          • Controller Heartbeat, status_heartbeat:

             This signal is a direct output from the Soft Error Mitigation solution. This signal exhibits
             pulses, specified in the Status Interface, which indicate the readback process is active. If,
             during the Observation state, these pulses become out-of-specification, the system-level
             supervisory function should conclude that the readback process has experienced a fault.
             This condition is an uncorrectable, essential error.

             In both UltraScale and UltraScale+ SSI implementations, which have a
             status_heartbeat output per SLR, it is necessary to monitor the heartbeat from all
             SLRs.

             status_heartbeat is undefined in other controller states and should only be observed
             during the Observation state.

             See Heartbeat.

          • CRC Failure Indicator, INIT_B: This signal is a direct output from the readback process. If
            the readback process detects a CRC failure, it asserts INIT_B. If, during the Observation
            state,

             INIT_B indicates an error and the controller does not respond with a state transition to
             correction within one second, the controller has experienced a fault. State transition can
             be determined using the Status Interface status_correction signal or the Monitor
             Interface state change report. This condition is an uncorrectable, essential error.

             In UltraScale and UltraScale+ SSI implementations, which have an internal CRC failure
             indicator per SLR, the indicators are wire-ORed to form the single INIT_B device pin.
             For UltraScale implementation, the Status Interface has a status_correction signal for
             each SLR.

             The CRC failure indicator, INIT_B , should only be observed during Observation and
             Detect only states and is undefined in other controller states.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                   103

## p.104

                                                                         Chapter 4: Designing with the Core




          • Controller Status Command and Report: Using the UART Interface uart_rx and
            uart_tx signals, the system-level supervisory function can periodically transmit a status
            command and confirm receipt of the expected status report. Provided the controller
            has not changed state, the system-level supervisory function should conclude that the
            controller has experienced a fault if the expected status report is not received within one
            second. This condition is an uncorrectable, essential error.

             In the use of this method, care should be taken to select the lowest frequency of the status
             command transmission that yields acceptable detection time of a "controller unresponsive"
             condition.

             Status command and report processing by the controller can be an undesirable source of
             additional latency. For example, a status command transmission period of 60 seconds might
             be a reasonable trade-off to guard against rare "controller unresponsive" conditions while
             not adding significant additional latency to general operation. As a counter example, one
             second would be a poor choice. In this counter example, the status reports could keep the
             UART helper block transmit buffer frequently non-empty, possibly resulting in throttling
             on the Monitor Interface, adding latency to error detection, correction, and classification
             activities.

             The controller status command and report method only functions in the Observation and
             Idle states. Assuming the UART helper block receive buffer is not in an overflow condition,
             status commands sent during other states are buffered and processed upon return to the
             Observation or Idle state.

          • Correction and Classification States: The Soft Error Mitigation solution transitions through
            the Correction and Classification states within the time specified in Table 9: Error
            Correction Latency, No Throttling on Monitor Interface/Equation 3: Correction Latency
            and Table 10: Error Classification Latency, No Throttling on Monitor Interface/Equation
            4: Classification Latency, provided there is no throttling on the Monitor Interface. Due to
            the infrequency of soft errors, the controller spends very little time in these states and
            normally transitions back to the Observation state, or less frequently, the Idle state.

             If the controller dwells continuously in either the Correction or Classification states in
             excess of one second, as observed on the Status Interface status_correction and
             status_classification signals, or on the Monitor Interface as indicated by the state
             change reports, the system-level supervisory function should conclude that the controller
             has experienced a fault. This is an uncorrectable, essential error.

             Independently, the system-level supervisory function might elect to monitor for conditions
             where the Soft Error Mitigation solution repeatedly corrects the same address. Many rare
             issues might generate this symptom, ranging from soft errors in the controller to hard
             errors in the device itself.

          • Detect Only Mode or State: The controller spends virtually all of its time in this state after
            it transitions into this mode after initialization or when it is commanded to do so. There
            are at least two methods for monitoring the controller in this state, each provides slightly
            different information about the health of the controller:



PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 104

## p.105

                                                                         Chapter 4: Designing with the Core




          • Controller Heartbeat, status_heartbeat: This signal is a direct output from the Soft Error
            Mitigation solution. This signal exhibits pulses, specified in the Status Interface, which
            indicates the readback process is active. If, during the Detect only state, these pulses
            become out-of-specification, the system-level supervisory function should conclude that
            the readback process has experienced a fault. This condition is an uncorrectable, essential
            error.

             In UltraScale and UltraScale+ SSI implementations, which have a status_heartbeat output
             per SLR, it is necessary to monitor the heartbeat from all SLRs.

             See Heartbeat.

          • CRC Failure Indicator, INIT_B: This signal is a direct output from the readback process. If
            the readback process detects a CRC failure, it asserts INIT_B. If, during the Detect only
            state, INIT_B indicates an error and the controller does not respond with a state transition
            to Idle within one second, the controller has experienced a fault. State transition can be
            determined using the Status Interface (to detect idle state) or the Monitor Interface state
            change report. This condition is an uncorrectable, essential error.

             In UltraScale and UltraScale+ SSI implementations, which have an internal CRC failure
             indicator per SLR, the indicators are wire-ORed to form the single INIT_B device pin, but
             the Status Interface for each SLR must be monitored for an Idle state separately.

             The CRC failure indicator, INIT_B, should only be observed during Observation and
             Detect only states and is undefined in other controller states.

       • Diagnostic Scan State: When commanded, the controller scans all the configuration memory
         in the device in this state and reports all ECC errors it encounters. Here is the recommended
         method for monitoring the controller in this state:

          • Controller Heartbeat, status_heartbeat: This signal is a direct output from the Soft Error
            Mitigation solution. This signal exhibits pulses, specified in the Status Interface, which
            indicate the readback process is active. If, during the Diagnostic Scan state, these pulses
            become out-of-specification, the system-level supervisory function should conclude that
            the readback process has experienced a fault. This condition is an uncorrectable, essential
            error.

             In UltraScale and UltraScale+ SSI implementations, which have a status_heartbeat output
             per SLR, it is necessary to monitor the heartbeat from all SLRs.

             See Heartbeat.

          • Idle and Injection States: The controller only enters the Idle state as a result of an
            uncorrectable error, or if specifically directed. In the event of an uncorrectable error, see
            the previous section about monitoring event reporting. Directed entry to the Idle state is
            generally for the purpose of issuing other commands for error injection or ICAP sharing. It
            is inadvisable to implement the “Observation State” point mentioned previously for status




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 105

## p.106

                                                                         Chapter 4: Designing with the Core




             command and report monitoring during the Idle state as it might conflict with commands
             issued by other processes at the application level. Instead, the application-level processes
             should test that any issued command completes and generates a response within one
             second. Otherwise, an uncorrectable, essential error has occurred and the application
             should report this to the system.

          • Fatal Error State: The controller only enters this state when it has detected an inconsistent
            internal state. This condition is observable on the Status Interface as the assertion of
            all seven state indicators, and might be observable on the Monitor Interface as a HLT
            message. In UltraScale SSI implementations, where more than one controller instance
            exists, the solution is considered halted if one or more of the controller instances halts
            or transitions to idle as a result of an uncorrectable error event. This is an uncorrectable,
            essential error.

       Even though it is optional to implement any system-level supervisory function that is described
       above, AMD recommends that at the minimum implement the following system-level supervisory
       function to ensure that the IP is healthy and functional when using the IP in mitigation modes:

       1. Confirm that IP has completed Boot and Initialization states and successfully transitions into
          Observation, Idle, or Detect only (based on mode selected) state after device configuration
          as discussed in the Boot and Initialization. INIT_B signal should not be observed in the Boot
          and Initialization states.
       2. Monitor status_heartbeat signal during Observation, Detect only, and Diagnostic Scan
          states to ensure that it is within the specification as discussed in the Heartbeat. An example
          of this monitoring logic is delivered in the example design. See the Functions.
       3. Ensure that IP has NOT halted or gone to Idle when it is deployed in any Mitigation and
          Detect modes. If either of these states occur, the IP has stopped any mitigation activity and
          can no longer detect or correct any SEU that might occur. This can be done by monitoring
          the status_* signals. An example logic to flag if the IP is halted is delivered in the example
          design. See the Functions.
       4. Monitor the INIT_B signal when the SEM controller is in the Observation and Detect
          only states. If INIT_B remains asserted for longer than one second and the controller has
          not transitioned to the Correction or Idle state respectively, this is an indication that a
          non-correctable error has occurred or that the IP is no longer responsive to mitigate errors as
          discussed in the CRC Failure Indicator, INIT_B.
       5. Buffer monitor_txdata[7:0] output into a FIFO to ease debugging of the IP behavior if
          required at a future point. This is recommended especially if the Monitor Interface is not used
          by the system. See the Monitor Interface.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 106

## p.107

                                                                         Chapter 4: Designing with the Core




Configuration Memory Masking
       By design, certain configuration memory bits can change value during design operation. This is
       frequently the case where logic slice resources are configured to implement LUTRAM functions
       such as Distributed RAM or Shift Registers. It also occurs when other resource types with
       Dynamic Reconfiguration Ports are updated during design operation.

       The memory bits associated with these resources must be masked so that they are excluded from
       CRC and ECC calculations to prevent false error detections. AMD FPGA devices implement
       configuration memory masking to prevent these false error detections. A global control
       signal, GLUTMASK_B, selects if masking is enabled or disabled. The controller always enables
       configuration memory masking.

       UltraScale devices implement fine grain masking at a resource level. This means individual
       resources, when configured for dynamic operation, have their configuration memory bits masked.
       Only the required memory bits are masked, without impacting unrelated memory bits. The
       masked bits are no longer monitored by the controller.

       Configuration memory reads of bits associated with masked resources return constant values
       (either logic one or logic zero). This prevents false error detections. Configuration memory writes
       to bits associated with masked resources are discarded. This prevents over-writing the contents
       of dynamic state elements with stale data. A side effect is that error injections into masked
       resources do not result in error detections.

       In many cases (for example, LUTRAM functions) it is possible for you to design to implement data
       protection on these bits for purposes of soft error mitigation. Another approach is to modify your
       design to eliminate the use of features that introduce configuration memory masking. LUTROM
       functions are not be masked by SEM IP, you have to refer to LUT properties for finding the LUT
       usage details.




Resets
       There is deliberately no reset for the controller because the entire configuration of the device
       cannot be reset. The controller is a monitor of the device configuration from the point when
       the device is configured until the power is removed (or it is reconfigured). The task of the SEM
       controller is to monitor and maintain the original configuration state and not restart from some
       interim (potentially erroneous) state.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 107
