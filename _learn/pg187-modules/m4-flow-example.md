# M4 Design Flow and Example Design (PG187 Ch5-6)

> Extracted from PG187 v3.1. Usage-relevant chapters only. Page numbers are the printed page numbers of the manual, usable for citation.

## p.108

                                                                                   Chapter 5: Design Flow Steps




                                                                                              Chapter 5


Design Flow Steps
       This section describes customizing and generating the core, constraining the core, and the
       simulation, synthesis, and implementation steps that are specific to this IP core. More detailed
       information about the standard AMD Vivado™ design flows and the IP integrator can be found in
       the following Vivado Design Suite user guides:

       • Vivado Design Suite User Guide: Designing IP Subsystems using IP Integrator (UG994)
       • Vivado Design Suite User Guide: Designing with IP (UG896)
       • Vivado Design Suite User Guide: Getting Started (UG910)
       • Vivado Design Suite User Guide: Logic Simulation (UG900)




Customizing and Generating the Core
       This section includes information about using AMD tools to customize and generate the core
       in the Vivado Design Suite. The SEM controller is device dependent and a device that supports
       SEM IP must be chosen. To customize and generate the core, locate the IP core in the Vivado IP
       catalog at FPGA Features and Design > Soft Error Mitigation > UltraScale Soft Error Mitigation
       and click it once to select it. Important information regarding the solution is displayed in the
       Details pane of the Project Manager window. Review this information before proceeding.

       Double-click the IP core in the Vivado IP catalog to open the customization dialog box, shown in
       Figure 21: SEM Controller Basic Tab.

       Note: The screen captures in this chapter are an illustration of the Vivado Integrated Design Environment
       (IDE). They might not represent the most recent version.

       The SEM controller IP customization Vivado IDE is organized in three tabs:

       • Basic: Provides customization options for the elementary SEU mitigation features including IP
         mode, target clock period, and structural options for the configuration primitives and helper
         blocks.

       • Advanced Mitigation: Provides customization options for more complex SEU mitigation
         features including error classification.

       • Summary: Provides a summary of the selected IP configuration specified in the Basic and
         Advanced Mitigation tabs. Review the selected configuration before generating the IP.



PG187 (v3.1) July 22, 2026
                                                                                        Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        108

## p.109

                                                                                        Chapter 5: Design Flow Steps




       Review each of the available options, and modify them as desired so that the SEM controller
       solution meets the requirements of the larger project into which it is integrated. The following
       subsections discuss the options in detail to serve as a guide.

             CAUTION! Each SEM controller generated is specific to the targeted device. If a controller design
             checkpoint (DCP) is generated for one device and used in a larger design targeted for a different device and
             hardware, the IP completes its boot and initialization process but it does not function correctly.


       Basic Tab
                                        Figure 21: SEM Controller Basic Tab




       Component Name and Symbol
       The name of the generated component is set by the Component Name field. The name
       “sem_ultra_0 ” is used in this example. The Component Symbol occupies the left half of
       the dialog box and provides a visual indication of the ports that exist on the component, given
       the current option settings. This diagram is automatically updated when the option settings are
       modified.

       Mode
       The SEM controller IP is available in six modes:



PG187 (v3.1) July 22, 2026
                                                                                             Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                               109

## p.110

                                                                                        Chapter 5: Design Flow Steps




       • Mitigation and Testing
       • Mitigation only
       • Detect and Testing
       • Detect only
       • Emulation
       • Monitoring

       Pick the mode based on your usage and application of the IP. A comparison table is provided
       at the bottom of the Vivado IDE to help you understand the feature differences between each
       mode.

       If error correction capability is desired, select either the Mitigation and Testing or Mitigation only
       modes. In these modes, the controller monitors the error detection circuits and reports error
       conditions. Additionally, it attempts to correct errors that are detected. In general most errors
       are correctable, and after successful correction, the controller signals that a correctable error has
       occurred and was corrected. For errors that are not correctable, the controller signals that an
       uncorrectable error has occurred and goes to Idle state.

       The error correction method uses the ECC syndrome to identify the exact location of the error in
       a frame. The frame containing the error is read, the relevant bit inverted, and the frame is written
       back. This is signaled as correctable.

       If the built-in error correction capability is not desired, select either the Detect, Emulation, or
       Monitoring modes. In the Detect mode, the IP is in the Detect only state after initialization
       completes and it continuously scans the configuration memory for SEU errors. After an error is
       detected, it reports the error and transition to the Idle state without performing any corrections.

       In Emulation and Monitoring modes, the IP is in the Idle state after initialization completes and
       you are not able to enable continuous scan of the configuration memory to detect and correct
       SEU errors (cannot transition to Observation state).

       Independent of the modes, there are error detection and reporting features available from the
       Idle state that you can command the controller to perform: Detect only and Diagnostic Scan.

       Error injection is a design verification function that provides a mechanism for you to create
       errors in Configuration Memory that model a soft error event. This is useful during integration
       or system-level testing to verify that the controller has been properly interfaced with system
       supervisory logic and that the system responds as desired when a soft error event occurs. The
       error injection feature is not available in the Mitigation only, Detect only, or Monitoring modes.

             TIP: When the Error Injection feature is disabled, the controller ignores the error injection command and
             does not transition to the error injection state.

       For a summary of features available in each mode, see Table 1: Mode Features.




PG187 (v3.1) July 22, 2026
                                                                                             Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                              110

## p.111

                                                                                   Chapter 5: Design Flow Steps




       Controller Clock Period
       The controller clock period is set by the Clock Period field. The error mitigation time decreases
       as the controller clock period decreases or as frequency increases. Therefore, the clock period
       should be as small as practical. The dialog box warns if the desired period exceeds the capability
       of the target device.

       For designs that require a data retrieval interface to fetch external data for error classification,
       an additional consideration exists. The example design implements an external memory interface
       that is synchronous to the controller. The controller clock frequency therefore also determines
       the external memory cycle time. The external memory system must be analyzed to determine its
       minimum cycle time, as it can limit the maximum controller clock frequency.

       Instructions on how to perform this analysis are located in Interfaces. However, this analysis
       requires timing data from implementation results. Therefore, AMD recommends the following:

       1. Generate the solution using the desired frequency or clock period setting.
       2. Extract the required timing data from the implementation results.
       3. Complete the timing budget analysis to determine maximum frequency.
       4. Re-generate the solution with a frequency at or below the calculated maximum frequency of
          operation.

       Note: When an evaluation board is targeted, the default Controller Clock Period is automatically selected
       to a specific clock frequency based pinout delivered in the example design.


       Structural Options
       The structural options are used to determine the organization of the required ICAP and
       FRAME_ECC primitives relative to the IP. You have the option to include the configuration
       primitive blocks either in the IP example design (generated with the example design of the IP) or
       as part of the scope of the IP (included in the out-of-context (OOC) design check point).

       The verification of the SEM controller IP includes the use of IP helper blocks and primitives that
       are delivered. For more information, see Structural Options.




PG187 (v3.1) July 22, 2026
                                                                                        Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        111

## p.112

                                                                              Chapter 5: Design Flow Steps




       Advanced Mitigation Tab
                            Figure 22: SEM Controller Advanced Mitigation Tab




       Enable Error Classification
       The Enable Error Classification check box is used to enable or disable the error classification
       feature. Error classification is available in the mitigation modes (Mitigation and Testing or
       Mitigation only) where error correction is enabled.

       The error classification feature uses the AMD Essential Bits technology to determine whether a
       detected and corrected soft error has affected the function of a user design.

       Essential Bits are those bits that have an association with the circuitry of the design. If an
       Essential Bit changes, it changes the design circuitry. However, it might not necessarily affect the
       function of the design.

       Without knowing which bits are essential, the system must assume any detected soft error has
       compromised the correctness of the design. The system-level mitigation behavior often results
       in disruption or degradation of service until the FPGA configuration is repaired and the design is
       reset or restarted.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                   112

## p.113

                                                                                         Chapter 5: Design Flow Steps




       For example, if the Vivado Bitstream Generator reports that 20% of the configuration memory is
       essential to an operation of a design, only two out of every 10 soft errors (on average) actually
       merits a system-level mitigation response. The error classification feature is a table lookup to
       determine if a soft error event has affected essential configuration memory locations. Use of this
       feature reduces the effective FIT of the design. The cost of enabling this feature is the external
       storage required to hold the lookup table.

       When error classification is enabled, the Fetch Interface is generated (as indicated by the
       Component Symbol) so that the controller has an interface through which it can retrieve external
       data. For the delivered example design, the Fetch Interface needs to be bridged to an external
       SPI flash. Additionally, a SPI flash master helper is included in the example design to enable this
       connection.

       If error classification is enabled, and a detected error has been corrected, the controller looks up
       the error location. Depending on the information in the table, the controller either reports the
       error as essential or non-essential. If a detected error cannot be corrected, this is because the
       error cannot be located. Therefore, the controller conservatively reports the error as essential
       because it has no way to look up data to indicate otherwise.

       If error classification is disabled, the controller unconditionally reports all errors as essential
       because it has no data to indicate otherwise.

       Note: This option is not available when an evaluation board is targeted.

             TIP: Error classification does not have to be performed by the controller. It is possible to disable error
             classification by the controller and implement it elsewhere in the system using location of the errors and
             the essential bit data provided by the implementation tools. The error report messages including their
             location are issued by the controller through the Monitor Interface.




PG187 (v3.1) July 22, 2026
                                                                                              Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                113

## p.114

                                                                                     Chapter 5: Design Flow Steps




       Summary Tab
                                   Figure 23: SEM Controller Summary Tab




       Review the configuration summary of the IP in the Summary tab to confirm each option is
       correct. Return to the previous tab, if necessary, to correct or change the selected options. After
       the options are reviewed and correct, click OK to complete the IP customization.


       User Parameter
       The following table shows the relationship between the fields in the Vivado IDE and the User
       Parameters (which can be viewed in the Tcl console).

       Table 33: Vivado IDE Parameter to User Parameter Relationship

               Vivado IDE Parameter                 User Parameter                            Default Value
        Mode                              c_feature_set, c_has_error injection   Mitigation and Testing
        Clock period                      N/A                                    125,000 ps
        Locate Config Prim                c_config_prim_loc                      Example design
        Enable Classification             c_feature_set                          FALSE




PG187 (v3.1) July 22, 2026
                                                                                              Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        114

## p.115

                                                                              Chapter 5: Design Flow Steps




       Output Generation
       For details, see the Vivado Design Suite User Guide: Designing with IP (UG896).




Constraining the Core
       This chapter contains details about applicable constraints.


       Required Constraints
       The SEM controller and the system-level design example require the specification of physical
       implementation constraints to yield a functional result that meets performance requirements.
       These constraints are provided with the system-level design example in an XDC file or files.

       For the AMD UltraScale+™ example design, two XDC constraints are delivered; one containing
       timing (*_synth.xdc ) and one containing placement constraints (*_impl.xdc ). For the
       UltraScale example design, a single XDC constraint is delivered containing both the timing and
       placement constraints. Regardless the number of XDC files delivered, the type of constraints in
       the XDC file or files are the same.

       To achieve consistent implementation results, the XDC provided with the solution must be used.
       For additional details on the definition and use of a XDC or specific constraints, see Vivado Design
       Suite User Guide: Getting Started (UG910).

       Constraints might require modification to integrate the solution into a larger project, or as a
       result of changes made to the system-level design example. Modifications should only be made
       with a thorough understanding of the effect of each constraint. Additionally, support is not
       provided for designs that deviate from the provided constraints.


       Contents of the Xilinx Design Constraints File
       Although the XDC delivered with each generated solution shares the same overall structure
       and sequence of constraints, the contents might vary based on options set at generation. The
       sections that follow define the structure and sequence of constraints using an AMD Kintex™
       UltraScale™ device implementation as an example.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 115

## p.116

                                                                               Chapter 5: Design Flow Steps




       Controller Constraints
       The controller, considered in isolation and regardless of options at generation, is a fully
       synchronous design. Fundamentally, it only requires a clock period constraint on the system
       clock input. In the generic XDC, this constraint is placed on the system-level design example
       clock input and propagated into the controller. The constraint is discussed in Example Design
       Constraints.

       The signal paths between the controller and the FPGA configuration system primitives must
       be considered as synchronous paths. By default, the paths between the ICAP or FRAME_ECC
       primitives and the controller are analyzed as part of a clock period constraint on the system
       clock, because the ICAP and FRAME_ECC clock pin is required to be connected to the same
       system clock signal.

       The exception to this is the following asynchronous ICAP signal outputs: PRERROR, PRDONE,
       and AVAIL pins. These signals are synchronized internally to the IP and hence additional
       constraints are needed to ignore these timing paths. See the set_false_path constraints
       listed in Example Design Constraints.

       In general, the ICAP that the controller interfaces with needs to be placed in the top ICAP in
       a given SLR. For monolithic devices, no specific placement constraints are required because the
       tool places the ICAP and FRAME_ECC correctly without any directives.

       For SSI devices, the tool requires a specific constraint to place the ICAP and FRAME_ECC in the
       correct SLR. See the set_property constraints listed in Example Design Constraints.

       Example Design Constraints
       The example design constraints are organized by constraint type and interface.

       Timing Constraints
       The first constraint in this group is for the system clock input for the entire design. The period
       constraint value is based on options set at generation:

        create_clock -name clk -period 125.0 [get_ports clk]

       This is followed by constraints to ignore the asynchronous output signals of the ICAP ports:

        set_false_path -from [get_pins {example_support_wrapper/
        example_support/example_cfg/cfg_icape3/CLK}] -to
        [get_pins {example_support_wrapper/example_support/sem_controller/inst/
        controller/controller_synchro_icap_prerror/sync_a/D}]
        set_false_path -from [get_pins {example_support_wrapper/
        example_support/example_cfg/cfg_icape3/CLK}] -to
        [get_pins {example_support_wrapper/example_support/sem_controller/inst/




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                      116

## p.117

                                                                              Chapter 5: Design Flow Steps




        controller/controller_synchro_icap_prdone/sync_a/D}]
        set_false_path -from [get_pins {example_support_wrapper/
        example_support/example_cfg/cfg_icape3/CLK}] -to
        [get_pins {example_support_wrapper/example_support/sem_controller/inst/
        controller/controller_synchro_icap_avail/sync_a/D}]

       The second set of constraints in this group is for the UART helper block, applying input/output
       timing constraints the interface. The input and output timing constraints are set at a single clock
       period.

        set_input_delay -clock clk -max -125.0 [get_ports uart_rx]
        set_input_delay -clock clk -min 250.0 [get_ports uart_rx]
        set_output_delay -clock clk -125.0 [get_ports uart_tx] -max
        set_output_delay -clock clk 0 [get_ports uart_tx] -min

       The third set of constraints in this group is for the SPI flash master helper block, and is
       only present when error classification is enabled and this helper block is generated. It applies
       input/output timing constraints to the interface. The input and output timing is of considerable
       importance, as the actual timing must be used in the analysis of the SPI bus timing budget.
       However, there is no hard requirement for input and output timing of the implemented FPGA. It
       varies based on the selected device and speed grade.

       As such, the input and output timing constraints are arbitrarily set at two times the period
       constraint. The additional constraint to use IOB flip-flops yields substantially better input and
       output timing than the constraint values suggest. It is the actual timing obtained from the timing
       report that should be used in the analysis of the SPI bus timing budget, not the constraint value.

        set_input_delay -clock clk -max -125.0 [get_ports spi_q]
        set_input_delay -clock clk -min 250.0 [get_ports spi_q]

        set_output_delay -clock clk -125.0 [get_ports spi_c] -max
        set_output_delay -clock clk 0 [get_ports spi_c] -min

        set_output_delay -clock clk -125.0 [get_ports spi_d] -max
        set_output_delay -clock clk 0 [get_ports spi_d] -min

        set_output_delay -clock clk -125.0 [get_ports spi_s_n] -max
        set_output_delay -clock clk 0 [get_ports spi_s_n] -min

        set_property IOB TRUE [get_cells example_support_wrapper/example_support/
        example_spi/example_spi_byte/spi_c_ofd]
        set_property IOB TRUE [get_cells example_support_wrapper/example_support/
        example_spi/example_spi_byte/spi_d_ofd]
        set_property IOB TRUE [get_cells example_support_wrapper/example_support/
        example_spi/example_spi_byte/spi_q_ifd]
        set_property IOB TRUE [get_cells example_support_wrapper/example_support/
        example_spi/spi_s_ofd]




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 117

## p.118

                                                                              Chapter 5: Design Flow Steps




       Placement Constraints
       The following constraints in the XDC implement a Pblock to place portions of the system-level
       design example into a bounded region of the selected device. The instances included in the
       Pblock depend on the options set at generation. The range values vary depending on device
       selection.

       The Pblock forces packing of the soft error mitigation logic into an area physically adjacent to the
       ICAP site in the device. Most importantly, this maintains reproducibility in timing results. It also
       improves resource usage; the Pblock forces tighter packing.

       The delivered Pblock is provided as an example. You are encouraged to further tighten the size of
       the Pblock to improve the resource usage and reduce physical footprint of the SEM controller.

        create_pblock sem
        resize_pblock [get_pblocks sem] -add {SLICE_X82Y75:SLICE_X87Y89}
        resize_pblock [get_pblocks sem] -add {RAMB36_X8Y14:RAMB36_X8Y17}
        resize_pblock [get_pblocks sem] -add {DSP48E2_X15Y30:DSP48E2_X15Y35}
        add_cells_to_pblock -pblock sem -cells [get_cells example_support_wrapper/
        example_support/example_spi/*]
        add_cells_to_pblock -pblock sem -cells [get_cells example_support_wrapper/
        example_support/example_uart/*]
        add_cells_to_pblock -pblock sem -cells [get_cells example_support_wrapper/
        example_support/sem_controller/*]

       The following constraints are also included to force the FRAME_ECC and ICAP placement to the
       top ICAP but this is not required for monolithic devices (tools can place them correctly with no
       directives).

        # Force FRAME_ECC to the site in this SLR.
        set_property LOC CONFIG_SITE_X0Y0 [get_cells example_support_wrapper/
        example_support/example_cfg/cfg_frame_ecce3]
        # Force ICAP to the site in this SLR.
        set_property LOC CONFIG_SITE_X0Y0 [get_cells example_support_wrapper/
        example_support/example_cfg/cfg_icape3]

       For SSI implementations, it is important that the FRAME_ECC and ICAP placement constraints
       are followed to ensure the functionality of the design.

       Pin Constraints
       The following constraints in the XDC are a template for assigning I/O pin locations to the
       top-level ports of the system-level example design. These assignments are board-specific and
       therefore cannot be automatically generated. The exception to this is when the design is targeted
       to support evaluation boards. See Appendix D: Using an Evaluation Board to Demonstrate SEM
       Controller Behavior. In these circumstances, the pin locations are compatible to the targeted
       board.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 118

## p.119

                                                                              Chapter 5: Design Flow Steps




       In other cases, apply these constraints by assigning valid I/O pin locations and standards for the
       target board:

        set_property IOSTANDARD <io standard> [get_ports clk]
        set_property PACKAGE_PIN <package pin> [get_ports clk]

        set_property IOSTANDARD <io standard> [get_ports uart_rx]
        set_property PACKAGE_PIN <package pin> [get_ports uart_rx]

        set_property IOSTANDARD <io standard> [get_ports uart_tx]
        set_property PACKAGE_PIN <package pin> [get_ports uart_tx]

        set_property IOSTANDARD <io standard> [get_ports spi_q]
        set_property PACKAGE_PIN <package pin> [get_ports spi_q]

        set_property IOSTANDARD <io standard> [get_ports spi_c]
        set_property PACKAGE_PIN <package pin> [get_ports spi_c]

        set_property IOSTANDARD <io standard> [get_ports spi_d]
        set_property PACKAGE_PIN <package pin> [get_ports spi_d]

        set_property IOSTANDARD <io standard>8 [get_ports spi_s_n]
        set_property PACKAGE_PIN <package pin> [get_ports spi_s_n]

       When selecting I/O pins for the UART or SPI flash interface, it is necessary that these I/O pins
       are placed in an I/O bank closest the SEM controller to ensure timing closure.

       Essential Bit Generation
       The following constraint is necessary to generate the essential bit information. This constraint is
       only available when Error Classification is enabled.

        set_property bitstream.seu.essentialbits yes [current_design]


       Constraints for UltraScale SSI Devices
       In the system-level design example, two to three controller instances are generated depending
       on the device. The controller instances are named to include an identification number ranging
       from 0 to 2. The controller instance numbering matches the hardware SLR number.

       For the tool to place the ICAP and FRAME_ECC primitives in each SLR correctly, the following
       constraints need to be applied (this is an example for SLR2):

        ## Force FRAME_ECC to the site in SLR 2.
        set_property LOC CONFIG_SITE_X0Y2 [get_cells example_support_wrapper/
        example_support/slr2_example_cfg/cfg_frame_ecce3]
        ## Force ICAPs to the site in SLR 2.
        set_property LOC CONFIG_SITE_X0Y2 [get_cells example_support_wrapper/
        example_support/slr2_example_cfg/cfg_icape3]




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                  119

## p.120

                                                                               Chapter 5: Design Flow Steps




       An area constraint is applied to each controller to keep controllers centrally located near their
       associated configuration logic primitives on each SLR. This is very similar to the constraints for
       non-SSI devices as they are repeated on a per-SLR basis.

       To ease timing closure, the shared blocks such as the UART and SPI flash master helper blocks
       might also have area constraints to locate them in the Master SLR, which is centrally located in
       the device.

       When selecting I/O pins for the UART or SPI flash interface, AMD recommends that these I/O
       pins are placed in an I/O bank within the Master SLR (instance 0 of the controller) and closest to
       that instance.

       Constraints for UltraScale+ SSI Devices
       In the system-level design example, only one controller instance is generated but two to four
       FRAME_ECC instances are generated depending on the device. The FRAME_ECC instances
       are named to include an identification number ranging from 0 to 3. The controller instance
       numbering matches the hardware SLR number.

       For the tool to place the ICAP and FRAME_ECC primitives correctly, the following constraints
       need to be applied (this is an example of two SLR devices):

        # Force FRAME_ECC to the site in this SLR.
        set_property LOC CONFIG_SITE_X0Y1 [get_cells example_support_wrapper/
        example_support/example_cfg/slr1_cfg_frame_ecce4]
        set_property LOC CONFIG_SITE_X0Y0 [get_cells example_support_wrapper/
        example_support/example_cfg/slr0_cfg_frame_ecce4]
        # Force ICAP to the site in this SLR.
        set_property LOC CONFIG_SITE_X0Y0 [get_cells example_support_wrapper/
        example_support/example_cfg/cfg_icape3]

       An area constraint is applied to the controller to place it in the Master SLR to keep the controller
       located near the associated ICAP.

       To ease timing closure, the shared blocks such as UART and SPI flash master helper blocks might
       also have area constraints to locate them in the Master SLR, which is centrally located in the
       device.

       When selecting I/O pins for the UART or SPI flash interface, AMD recommends that these I/O
       pins are placed in an I/O bank within the Master SLR and closest to the controller.


       Device, Package, and Speed Grade
       This section is not applicable for this IP core.


       Clock Frequency
       This section is not applicable for this IP core.



PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                  120

## p.121

                                                                              Chapter 5: Design Flow Steps




       Clock Management
       This section is not applicable for this IP core.


       Clock Placement
       This section is not applicable for this IP core.




Simulation
       For comprehensive information about Vivado simulation components, as well as information
       about using supported third-party tools, see the Vivado Design Suite User Guide: Logic Simulation
       (UG900).

       Design simulations that instantiate the controller are supported. In other words, including
       the controller in a larger project does not adversely affect the ability to run simulations of
       functionality unrelated to the controller. However, it is not possible to observe the controller
       behaviors in simulation. Design simulation including the controller compiles, but the controller
       does not exit the Initialization state. Hardware-based evaluation of the controller behaviors is
       required.




Synthesis and Implementation
       The SEM core should be synthesized and implemented with the provided example design. For
       more details, see Implementation.

       For details about synthesis and implementation using the Vivado Design Suite, see the Vivado
       Design Suite User Guide: Designing with IP (UG896).




Integration and Validation
       In the development of a complex system, early integration and continual validation of major
       functional blocks and interfaces is an important best practice. Significant design changes
       near the end of the development cycle (late integration) or postponing system performance
       measurements (late validation) increase risk.




PG187 (v3.1) July 22, 2026
                                                                                  Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    121

## p.122

                                                                                    Chapter 5: Design Flow Steps




       Include integration and validation milestones in your project planning and support them
       with a plan to confirm system functionality and performance throughout the development
       cycle. Starting as early as possible and incrementally including as much functionality as
       practical provides the most time for system evaluation under representative workloads. This
       recommendation complements the commonly used bottom-up design approach, facilitating
       design reuse and IP-based design.

       Integration of the SEM IP Core

       The SEM IP core has a small programmable logic footprint, but activates the programmable logic
       configuration memory system. The configuration memory system works much like a conventional
       SRAM, except that it is physically distributed throughout the programmable logic array. Like
       all other digital switching activity in the device, activity in the configuration memory system
       generates power noise.

       In all device families supported by the SEM IP core, the power noise contribution from the
       configuration memory system is minor, provided all implementation requirements and design
       guidance is observed.

             RECOMMENDED: AMD strongly recommends system designers integrating the SEM IP core to use the
             current version and to keep current with the SEM IP core design advisories and known issues through
             Answer Records for Soft Error Mitigation IP Solutions.

       Integrate the SEM IP core as early as possible, ideally at the start of the project. Because the
       SEM IP core can automatically initialize, the first pass integration of this core can be as simple as
       instantiating it, connecting a clock, and adding tie-offs to other input ports. As part of this early
       infrastructure, AMD recommends implementing the SEM IP core provisioning controls to allow
       the system to enable/disable the SEM IP core clock and enable/disable the SEM IP core ICAP
       grant. System provisioning of the SEM IP core provides deployment flexibility and also facilitates
       debug of the SEM IP core integration.

       At a later point, the integration can be expanded through definition and implementation of an
       interface for command/status exchange between the system and the SEM IP core. The preferred
       method for this uses ASCII communication over the SEM IP core Monitor Interface, either with
       the UART helper block for a serial connection, or without the UART helper block for a parallel
       connection using communication FIFOs.

       Although the status exchange alone is adequate for the system to log and parse events reported
       by the SEM IP core, the command exchange is critical to support error injection. Without error
       injection, there is no practical way to completely test the integration of the SEM IP core and
       the system response to the SEM IP core event reports, outside of an accelerated particle test
       at a radiation effects facility. Error injection can also be useful for a minor aspect of continual
       validation.




PG187 (v3.1) July 22, 2026
                                                                                        Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                         122

## p.123

                                                                                     Chapter 5: Design Flow Steps




       Validation with the SEM IP Core

       In a deployed system containing the SEM IP core, the configuration memory system activity is a
       mix of reads and writes during the SEM IP core initialization state. Afterwards, the activity is set
       to 100% reads during the Observation state to perpetually scan the configuration memory for
       single event upsets. Given the exceptionally low upset rate of the AMD configuration memory
       in a terrestrial environment (that is, mean time between upset is decades at sea level in NYC),
       the SEM IP core rarely transitions out of the Observation state into the Correction state during
       which writes can take place.

       Continual validation of a system containing the SEM IP core should use a representative SEM
       IP core workload to ensure validation results is representative of the system in deployment.
       Provided the system provisions the SEM IP core to complete the Initialization and enter the
       Observation state, the default workload of configuration memory scanning with no upsets is not
       only the easiest, but also representative for validation.

       If desired, the SEM IP core error injection feature can be used to incorporate an occasional error
       detection and correction into the workload.

             IMPORTANT! AMD does not recommend "stress testing" with high rate error injection to generate a large
             number of error detection and correction events, as this stimulus is unnatural and can yield validation
             results that are irrelevant to reliable operation of the system.

       Continual validation of the system should extend beyond the research and development phase
       into production testing. With the SEM IP core, this requires little to no additional effort, as the
       system provisioning during production testing need to only enable the SEM IP core.




PG187 (v3.1) July 22, 2026
                                                                                          Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                          123

## p.124

                                                                                   Chapter 6: Example Design




                                                                                           Chapter 6


Example Design
       This section provides an overview of the AMD UltraScale™ architecture SEM controller
       system-level example design and the interfaces it exposes. The system-level example design
       encapsulates the controller and various helper blocks that serve to interface the controller to
       other devices. These helper blocks can include I/O Pins, I/O Interfaces, Memory Controllers, or
       application-specific system management interfaces.

       The system-level example design is verified along with the controller. As delivered, the system-
       level example design is not a “reference design,” but an integral part of the total solution. While
       you have the flexibility to modify the system-level example design, the recommended approach
       is to use it as delivered.




Functions
       The system-level example design can be divided into two general functional groups:

       • Support layer (<component_name>_support )
       • Example layer (<component_name>_example_design )

       The support layer and its sub-layers, contains all the integral logic of the total Soft Error
       Mitigation solution. This includes, the instantiations of the following logic:

       • The helper blocks required to connect the IP to external devices:
       • The UART helper block, a bridge between controllers and a standard RS-232 port. The
         resulting interface can be used to exchange commands and status with controllers. This
         interface is designed for connection to processors.
       • The SPI flash master helper block, a bridge between controllers and a standard SPI bus. The
         resulting interface can be used to fetch data by controllers. This helper block is only present
         when the classification feature is enabled and is designed for connection to standard SPI flash.
       • Configuration system primitives instantiation required by the IP.
       • Clocking primitive used to distribute the core system clock.

       The verification of the SEM controller IP includes these blocks and integrating of this logic into a
       design is recommended and is fully supported.




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                  124

## p.125

                                                                                   Chapter 6: Example Design




       The example layer contains instantiation of the support layer and several VIO cores that eases
       the ability to visually inspect the IP status and dynamically drive inputs to the IP that do not
       require connection to external devices.

       Additionally, this example layer also provides logic to illustrate how you can monitor the Status
       Interface to ensure that the IP is behaving as expected. The following status error signals are
       provided:

       • heartbeat_timeout: This signal asserts when the heartbeat stops toggling for more than 1
         second when the SEM controller is in the expected states.

       • heartbeat_timeout_sticky: This is a sticky version of the heartbeat_timeout signal. After
         assertion, it stays asserted the rest of the time until the design is reconfigured.

       • status_irregular_sticky: This is a sticky signal that asserts if more than one status signal is
         asserted in the same clock cycle.

       • status_halt: This is a signal that asserts when the IP is halted due to a fatal error (all status
         signals are asserted).

       The monitoring of the status signals is described further in the Systems.

       For monolithic devices, there are four VIO IP cores instantiated:

       • <component_name>_vio_si14: Displays SEM controller Status Interface and status error
         signals.

       • <component_name>_vio_so32: Defines the fetch_tbladdr input for the Fetch Interface.
         Only available when error classification is enabled.

       • <component_name>_vio_si1_so5: Displays output and defines input for the ICAP Arbitration
         and Auxiliary Interfaces.

       • <component_name>_vio_si1_so41 or so45: Displays output and defines input for the
         Command Interface.

       For UltraScale SSI devices, there is a VIO core for each SLR and another VIO core to drive inputs
       that are shared by all SLRs:

       • <component_name>_vio_slr_si16_so2: Displays all outputs and defines inputs for the Status
         and ICAP Arbitration Interfaces for a single SLR.

       • <component_name>_vio_generic_so44 or so76: Drives shared SLR inputs for Auxiliary,
         Command, and Fetch Interfaces. Inputs for the Fetch Interface is only available when error
         classification is enabled and it increases the number of output probes from 44 to 76.

       For UltraScale+ SSI devices, there are four VIO IP cores instantiated:

       • <component_name>_vio_si17 or si20 or si23: Displays SEM controller Status Interface and
         status error signals.




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       125

## p.126

                                                                                                                                   Chapter 6: Example Design




        • <component_name>_vio_so32: Defines the fetch_tbladdr input for the Fetch Interface.
          Only available when error classification is enabled.

        • <component_name>)_vio_si1_so5: Displays output and defines input for the ICAP Arbitration
          and Auxiliary Interfaces.

        • <component_name>_sio_si1_so45: Displays output and defines input for the Command
          Interface.

        Combined, the support and example layer provides a complete SEU mitigation solution for you
        to evaluate. The system-level design example is also provided as RTL source code unlike the
        controller itself to allow flexibility in system-level interfacing.

        The following figure shows a block diagram of the system-level design example for non-SSI
        devices. The blocks drawn in gray only exist in certain configurations.

                              Figure 24: Example Design Block Diagram for Non-SSI Devices
                      System-Level Design Example


                                                            System-Level Solutions (support_wrapper)


                                                                    Support Layer (support)
                             VIO
                                         Fetch_tbladdr


                                                                                  Configuration Logic
                             VIO
                                         Status                                                FRAME                        UART Helper Block             UART
                                         Interface and                           ICAP                                                                     Interface
                                                                                                ECC
                                         Status Error
                                         Signals
                                                                    ICAP Interface                    FRAME_ECC
                                                                                                      Interface       Monitor Interface
                             VIO
                                         Auxiliary and
                                         ICAP Arbitration
                                         Interfaces                                  SEM Controller                                                       SPI
                                                                                                                             SPI Flash Master
                                                                                        (DCP)                                  Helper Block               Interface
                             VIO
                                        Command                                                          Fetch Interface
                                        Interface




      System Clock
                                                                 BUFGCE
          Interface



                                                                                                                                                             X16178-091321




        The following figure shows a block diagram of the system-level design example for UltraScale SSI
        devices. The blocks drawn in gray only exist in certain configurations.




PG187 (v3.1) July 22, 2026
                                                                                                                                          Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                                         126

## p.127

                                                                                                                            Chapter 6: Example Design




                         Figure 25: Example Design Block Diagram for UltraScale SSI Devices
                         System-Level Design Example

                                                System-Level Solutions (support_wrapper)


                                                              Support Layer (support)

                                                                               Configuration Logic

                                                                                           FRAME
                                                                                 ICAP
                                                                                            ECC




                                                                                                     Status and ICAP Arbitration
                                                                                                              Signals                    SLR
                                                                                Controller Netlist
                                                                                                                                         VIO


                          SLR
                          (Slave, Optional)




                                                                                                         SPI Flash Master
                                                                               Configuration Logic       Helper Block SSI                      SPI Interface
                                                                                           FRAME
                                                                                 ICAP
                                                                                            ECC




                                                                                                     Status and ICAP Arbitration
                                                                                                              Signals                    SLR
                                                                                                                                         VIO
                                                                                Controller Netlist




                                                                                                            UART Helper                        UART Interface
                                                                                                             Block SSI

                          SLR
                          (Master, Required)


                                                                               Configuration Logic
                                                                                           FRAME
                                                                                 ICAP
                                                                                            ECC




                                                                                                     Status and ICAP Arbitration
                                                                                                              Signals                    SLR
                                                                                Controller Netlist                                       VIO


                             Shared                Input
                              VIO                 Pipeline     Auxiliary, Command, and
                                                                fetch_tbladdr Signals




         System Clock
                                                   BUFGCE
             Interface

                            SLR
                            (Slave, Optional)


                                                                                                                                                         X25738-091321




PG187 (v3.1) July 22, 2026
                                                                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                                         127

## p.128

                                                                             Chapter 6: Example Design




       The following figure shows a block diagram of the system-level design example for UltraScale+
       SSI devices. The blocks drawn in gray only exist in certain configurations.




PG187 (v3.1) July 22, 2026
                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                             128

## p.129

                                                                                                                Chapter 6: Example Design




                         Figure 26: Example Design Block Diagram for UltraScale+ SSI Devices

                           System-Level Design Example

                                                         System-Level Solutions (support_wrapper)



                                                                                  Configuration Logic
                                                                                          FRAME
                                                                                           ECC


                           SLR
                           (Slave)




                                                                                  Configuration Logic
                                                                                          FRAME
                                                                                           ECC


                           SLR
                           (Slave)



                                                                             Support Layer (Support), Netlist
                               VIO
                                      Fetch_tbladdr
                                                                                 Configuration Logic
                                                                                             FRAME
                                                                                   ICAP
                               VIO                                                            ECC

                                      Status                                                                     UART Helper      UART
                                      Interface                                                                     Block         Interface

                               VIO
                                      Auxiliary and
                                      ICAP Arbitration
                                      Interface                                    SEM Controller                SPI Flash
                                                                                                                                  SPI
                                                                                                                Master Helper
                               VIO                                                                                                Interface
                                      Command                                                                      Block
                                      Interface


           Clock Input                                      BUFGCE
                           SLR
                           (Master)



                                                                                  Configuration Logic
                                                                                          FRAME
                                                                                           ECC




                          SLR
                          (Slave)
                                                                                                                                      X18678-091321




PG187 (v3.1) July 22, 2026
                                                                                                                  Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                     129

## p.130

                                                                                   Chapter 6: Example Design




Port Descriptions
       The following figure shows the example design ports for all devices. The ports are clustered
       into three groups. The groups shaded in gray only exist when the error classification feature is
       enabled.

                                         Figure 27: Example Design Ports

                          System Clock       clk                 uart_tx         UART
                            Interface                                          Interface
                                                                 uart_rx

                                                                   spi_c

                                                                   spi_d
                                                                                SPI Interface
                                                                 spi_s_n

                                                                   spi_q

                                                                                    X25739-091321




       In an SSI device, each SLR is numbered. There are two numbering methods: hardware SLR
       numbering and software SLR numbering.

       A hardware SLR number represents the configuration order of the SLR in the device. The Master
       SLR, which is always present, is hardware SLR 0. The hardware SLR numbers of additional Slave
       SLRs are approximately assigned radially outward from the Master SLR.

       For UltraScale devices, a controller instance located in an SLR determines the hardware SLR
       number at runtime by reading the IDCODE register through the ICAP on the SLR. In all command
       and status exchanges with controllers implemented in an SSI device, hardware SLR numbering is
       used.

       A software SLR number represents the bottom-to-top physical order of the SLR in the device.
       The Master SLR, which is always present, has a software SLR number that varies by device.
       The software SLR numbers are prominently visible in the device view presented by the AMD
       development software.

       The following table details the mapping between hardware SLR numbers and software SLR
       numbers.

       Table 34: Device Number SLR

                Device               Software SLR Number   Hardware SLR Number                      SLR Type
        KU115                                 1                            1                          Slave
                                              0                            0                         Master
        VU125                                 1                            1                          Slave
                                              0                            0                         Master




PG187 (v3.1) July 22, 2026
                                                                                       Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                         130

## p.131

                                                                             Chapter 6: Example Design




       Table 34: Device Number SLR (cont'd)

                  Device          Software SLR Number      Hardware SLR Number         SLR Type
        VU190                                2                           2               Slave
                                             1                           0              Master
                                             0                           1               Slave
        VU440                                2                           2               Slave
                                             1                           0              Master
                                             0                           1               Slave
        VU5P/VU7P/VU35P/VU45P                1                           1               Slave
                                             0                           0              Master
        VU9P                                 2                           2               Slave
                                             1                           0              Master
                                             0                           1               Slave
        VU11P/VU37P/VU47P                    2                           2               Slave
                                             1                           1               Slave
                                             0                           0              Master
        VU13P                                3                           3               Slave
                                             2                           2               Slave
                                             1                           0              Master
                                             0                           1               Slave
        VU27P/VU29P                          3                           3               Slave
                                             2                           2               Slave
                                             1                           0              Master
                                             0                           1               Slave
        U55N                                 1                           1               Slave
                                             0                           0              Master
        U55C                                 2                           2               Slave
                                             1                           1               Slave
                                             0                           0              Master
        XCVU57P                              2                           2               Slave
                                             1                           1               Slave
                                             0                           0              Master
        XCVU19P                              3                           3               Slave
                                             2                           2               Slave
                                             1                           0              Master
                                             0                           1               Slave
        XCVU15P                              3                           3               Slave
                                             2                           2               Slave
                                             1                           0              Master
                                             0                           1               Slave
        XCVU23P                              0                           0              Master




PG187 (v3.1) July 22, 2026
                                                                                 Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                            131

## p.132

                                                                                     Chapter 6: Example Design




       Table 34: Device Number SLR (cont'd)

                Device             Software SLR Number       Hardware SLR Number                SLR Type
        XCK26                                 1                          1                        Slave
                                              0                          0                        Master


       Note: Understanding and translating the SLR numbering methods is not necessary for successful
       implementation of controllers in an SSI device. However, this information might be useful with error
       injection if it is desired to direct an injected error to a specific SLR.

       The example design ports for UltraScale SSI devices are the same as monolithic devices because
       the delivered UART and SPI flash master helper blocks combine all the Fetch and Monitor
       Interfaces of each controller (per SLR) to provide a single interface to manage and interact with
       IPs. However, if the ports on the support_wrapper hierarchy are inspected, you will find
       that some interface ports (for example, Status Interface) become buses, where the bus width is
       determined by the number of SLRs in the SSI devices.

       The system-level design example does not have a reset port. The controller automatically
       initializes itself. The controller then initializes the helper blocks, as required.

       The system-level design example is a fully synchronous design using clk as the single clock. All
       state elements are synchronous to the rising edge of this clock. As a result, the interfaces are
       generally synchronous to the rising edge of this clock.

       All interfaces available in the system-level design example including their system requirements
       has been discussed in Chapter 3: Product Specification and Chapter 4: Designing with the Core
       in detail. The following links are given as a convenience:

       • System Clock Interface: Port Description (System Clock Interface) and Usage (System Clock
         Interface).

       • Status Interface: Port Description (Status Interface) and Usage (Status Interface).

       • Command Interface: Port Description (Command Interface) and Usage (Command Interface).

       • UART Interface: Port Description (UART Interface) and Usage (UART Interface).

       • SPI Interface: Port Description (SPI Interface) and Usage (SPI Interface).




Implementation
       The example design is not generated by default. The example design is generated by user request
       and can be opened in a new instance of AMD Vivado™. This allows you to view and modify the
       example of various cores being used without touching their own design. To generate the example
       design, right-click the XCI file under Design Sources and select Open IP Example Design.




PG187 (v3.1) July 22, 2026
                                                                                        Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        132

## p.133

                                                                                        Chapter 6: Example Design




       Note: SEM IP Example Design provides pin constraints for AMD Evaluation Boards. For others, add pin out
       assessments to xdc. For more information, refer to Pin Constraints.


       Run Synthesis and Implementation
       Synthesis and implementation can be run separately by clicking on the appropriate option in the
       left side menu.


       Generate the Bitstream
       When configured to use the optional error classification, a Tcl property must be set prior
       to bitstream generation to enable essential bits. For Tcl property syntax, see Essential Bit
       Generation.

       For these configurations, bitstream generation requires a large amount of system RAM.


       Creating the External Memory Programming File
       If the solution requires external data storage to support error classification, an additional
       Tcl script is called to post-process special write_bitstream output files into a SPI flash
       programming file.

       The makedata.tcl script is generated in the example project. After bitstream generation is
       complete, locate the script on disk, and source this script in the Tcl Console.

        source <path to component_name>_ex/imports/makedata.tcl
        source sem_ultra_0_ex/imports/makedata.tcl

       Next, locate the implementation results directory. Click the Design Runs tab, select the
       implementation run, and note the Run directory indicated in the Implementation Run Properties
       window. From the Tcl Console, navigate to the implementation results directory to run the
       makedata script over the write_bitstream output files.

        cd <path to component_name>_ex/<component_name>_ex.runs/impl_1
        cd sem_ultra_0_ex/sem_ultra_0_ex.runs/impl_1

       Next, execute the commands outlined in these steps. For monolithic devices, only one *.ebd file
       is generated by write_bitstream and this filename is passed as an argument. For UltraScale
       SSI devices, a separate *.ebd file is generated for each SLR in the device.

       Note: In 2017.1, classification feature is not supported in UltraScale+ SSI devices.

       To pack the essential bits data from all *.ebd files into one SPI flash data file, a space-separated
       list of *.ebd filenames are passed as arguments.

        makedata -ebd <ebd filename(s)> datafile




PG187 (v3.1) July 22, 2026
                                                                                              Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        133

## p.134

                                                                                         Chapter 6: Example Design




       Example for monolithic devices:

        makedata -ebd sem_ultra_0_example_design.ebd datafile

       Example for SSI devices with three SLR:

        makedata -ebd sem_ultra_0_example_design_0.ebd
        sem_ultra_0_example_design_1.ebd sem_ultra_0_example_design_2.ebd datafile

       The command creates the VMF, BIN, and MCS files.

             RECOMMENDED: There are two types of files delivered for the makedata.tcl file depending on the
             target device and required SPI flash device needed, see Table 32: External Storage Requirements. Different
             SPI flash programming file needs to be generated and hence requiring different post-processing of the
             write_bitstream output files. AMD recommends that you use the makedata.tcl file generated
             for the example design of the targeted device and not reuse the makedata.tcl file from a different
             project.




External Memory Programming File
       When error classification is enabled, an image of the essential bit lookup data is required. The
       size of the data set is a function of the target device. The data sets are generated by the
       write_bitstream application.

       The format of the data is required to be binary, using the full data set generated by
       write_bitstream. The external storage must be byte addressable. A small table is required
       at the address specified to the SEM controller through fetch_tbladdr[31:0]. By default,
       fetch_tbladdr[31:0] is zero.

       For non-SSI devices, the table format is:

       • Byte 0: 32-bit pointer to start of essential bit data, byte 0 (least significant byte)

       • Byte 1: 32-bit pointer to start of essential bit data, byte 1

       • Byte 2: 32-bit pointer to start of essential bit data, byte 2

       • Byte 3: 32-bit pointer to start of essential bit data, byte 3 (most significant byte)

       • Remaining 124 bytes: Reserved, filled with ones

       For SSI devices, the table format is:

       • Byte 0: 32-bit pointer to start of hardware SLR0 (master) essential bit data, byte 0 (least
         significant byte)

       • Byte 1: 32-bit pointer to start of hardware SLR0 (master) essential bit data, byte 1




PG187 (v3.1) July 22, 2026
                                                                                            Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                              134

## p.135

                                                                                 Chapter 6: Example Design




       • Byte 2: 32-bit pointer to start of hardware SLR0 (master) essential bit data, byte 2

       • Byte 3: 32-bit pointer to start of hardware SLR0 (master) essential bit, byte 3 (most significant
         byte)

       • Byte 4: 32-bit pointer to start of hardware SLR1 essential bit data, byte 0 (least significant
         byte)

       • Byte 5: 32-bit pointer to start of hardware SLR1 essential bit data, byte 1

       • Byte 6: 32-bit pointer to start of hardware SLR1 essential bit data, byte 2

       • Byte 7: 32-bit pointer to start of hardware SLR1 essential bit, byte 3 (most significant byte)

       • Byte 8: 32-bit pointer to start of hardware SLR2 essential bit data, byte 0 (least significant
         byte)

       • Byte 9: 32-bit pointer to start of hardware SLR2 essential bit data, byte 1

       • Byte 10: 32-bit pointer to start of hardware SLR2 essential bit data, byte 2

       • Byte 11: 32-bit pointer to start of hardware SLR2 essential bit, byte 3 (most significant byte)

       • Byte 12: 32-bit pointer to start of hardware SLR3 essential bit data, byte 0 (least significant
         byte)

       • Byte 13: 32-bit pointer to start of hardware SLR3 essential bit data, byte 1

       • Byte 14: 32-bit pointer to start of hardware SLR3 essential bit data, byte 2

       • Byte 15: 32-bit pointer to start of hardware SLR3 essential bit, byte 3 (most significant byte)

       • Remaining 112 bytes: Reserved, filled with ones

       A pointer value of 0xFFFFFFFF is used if a particular block of data is not present. The essential
       bit data can be located at any addresses provided each data block is contiguous and it is possible
       to perform a read burst through each data block.

       For SPI flash that does not support read burst across device boundaries, data blocks must be
       located so that they do not straddle any of these device boundaries. For example, many SPI flash
       of a density greater than 256 Mbit do not allow read burst across 256 Mbit boundaries.

       The Tcl script, which post processes the write_bitstream output files, generates three
       outputs:

       • An Intel hex data file (MCS) for programming SPI flash devices
       • A raw binary data file (BIN) for programming SPI flash devices
       • An initialization file (VMF) for loading SPI flash simulation models




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    135
