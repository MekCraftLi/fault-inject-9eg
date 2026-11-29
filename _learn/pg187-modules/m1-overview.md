# M1 Overview and Adoption (PG187 Ch1-2)

> Extracted from PG187 v3.1. Usage-relevant chapters only. Page numbers are the printed page numbers of the manual, usable for citation.

## p.5

                                                                                    Chapter 1: Introduction




                                                                                        Chapter 1


Introduction
       The AMD LogiCORE™ IP UltraScale architecture Soft Error Mitigation (SEM) controller is
       an automatically configured, pre-verified solution to detect and correct soft errors in the
       configuration memory of AMD FPGAs. Soft errors are unintended changes to the values stored
       in state elements caused by ionizing radiation.

       The SEM controller does not prevent soft errors; however, it provides a method to better
       manage the system-level effects of soft errors. Proper management of these events can increase
       reliability and availability, and reduce system maintenance and downtime costs.




Features
       • Typical detection latency of 13 ms for KU040.
       • Integration of built-in silicon primitives to fully leverage and improve upon the inherent error
         detection capability of the FPGA.
       • Six convenient modes:
          ○   Mitigation and Testing

          ○   Mitigation only

          ○   Detect and Testing

          ○   Detect only

          ○   Emulation

          ○   Monitoring

       • Optional error correction based on error-correction code (ECC) algorithm with expedited
         correction time for multi-bit errors across adjacent frames.
       • Using AMD Essential Bits technology, optional error classification to determine if a soft error
         has affected the function of the design.
       • Increases uptime by avoiding disruptive recovery approaches for errors that have no effect on
         design operation.
       • Reduces effective failures-in-time (FIT).




PG187 (v3.1) July 22, 2026
                                                                                  Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                      5

## p.6

                                                                                                           Chapter 1: Introduction




       • Optional error injection and convenient debug feature to support evaluation of SEM controller
         applications.
       • ICAP arbitration interface available to ease internal configuration access port (ICAP) primitive
         sharing.
       • Ability to continuously monitor the Configuration Memory and report the first error (ECC or
         cyclic redundancy check (CRC)) without correcting the error (Detect only)
       • Ability to perform a diagnostic scan of the Configuration Memory and report all errors
         detected by frame level ECC (Diagnostic Scan)
       • An Appendix G: IP Design Checklist is provided to assist in the use and integration of the SEM
         controller.




IP Facts
                                                   AMD LogiCORE™ IP Facts Table
                                                                 Core Specifics
        Supported Device Family1                   AMD UltraScale+™1, AMD UltraScale™
        Supported User Interfaces                  RS-232, SPI
        Resources                                  See Resource Utilization
                                                             Provided with Core
        Design Files                               Encrypted register transfer level (RTL)
        Example Design                             Verilog
        Test Bench                                 N/A
        Constraints File                           Xilinx Design Constraints (XDC)
        Simulation Model                           N/A
        Supported S/W Driver2                      N/A
                                                             Tested Design Flows2
        Design Entry                               AMD Vivado™ Design Suite
        Simulation                                 N/A
        Synthesis                                  Vivado Synthesis
                                                                   Support
        Release Notes and Known Issues             Master Answer Record: 63609
        All Vivado IP Change Logs                  Master Vivado IP Change Logs: 72775
                                                              Support web page
        Notes:
        1.   For a complete list of supported devices, see the AR 63609.
        2.   For the supported versions of third-party tools, see the Vivado Design Suite User Guide: Release Notes, Installation, and
             Licensing (UG973)




PG187 (v3.1) July 22, 2026
                                                                                                         Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                   6

## p.7

                                                                                         Chapter 2: Overview




                                                                                          Chapter 2


Overview
       Ionizing radiation is capable of inducing undesired effects in most silicon devices. Broadly, an
       undesired effect resulting from a single event is called a single event effect (SEE). In most cases,
       these events do not permanently damage the silicon device; SEEs that result in no permanent
       damage to the device are called soft errors. However, soft errors have the potential to reduce
       reliability.

       AMD devices are designed to have an inherently low susceptibility to soft errors. However, AMD
       also recognizes that soft errors are unavoidable within commercial and practical constraints. As
       a result, AMD has integrated soft error detection and correction capability into many device
       families.

       In many applications, soft errors can be ignored. In applications where higher reliability is desired,
       the AMD UltraScale™ architecture SEM controller can ensure a higher level of reliability.

       If your application benefits from using the SEM controller, the Appendix G: IP Design Checklist
       provides a list of guidance and considerations when using and integrating the SEM controller.




Navigating Content by Design Process
       AMD Adaptive Computing documentation is organized around a set of standard design
       processes to help you find relevant content for your current development task. You can access
       the AMD Versal™ adaptive SoC design processes on the Design Hubs page. You can also use the
       Design Flow Assistant to better understand the design flows and find content that is specific to
       your intended design needs. This document covers the following design processes:

       • Hardware, IP, and Platform Development: Creating the PL IP blocks for the hardware
         platform, creating PL kernels, functional simulation, and evaluating the AMD Vivado™ timing,
         resource use, and power closure. Also involves developing the hardware platform for system
         integration. Topics in this document that apply to this design process include:

          • Port Descriptions
          • Interfaces
          • Customizing and Generating the Core
          • Chapter 6: Example Design




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        7

## p.8

                                                                                        Chapter 2: Overview




Memory Types
       If a soft error occurs, one or more memory bits are corrupted. The memory bits affected can be
       in the device configuration memory (which determines the behavior of the design), or might be in
       design memory elements (which determines the state of the design). The following four memory
       categories represent a majority of the memory in a device:

       • Configuration Memory: Storage elements used to configure the function of the design loaded
         into the device. This includes function block behavior and function block connectivity. This
         memory is physically distributed across the entire device and represents the largest number
         of bits. Only a fraction of the bits are essential to the proper operation of any specific design
         loaded into the device.

       • Block Memory: High capacity storage elements used to store design state. As the name
         implies, the bits are clustered into a physical block, with several blocks distributed across the
         entire device. Block Memory represents the second largest number of bits.

       • Distributed Memory: Medium capacity storage elements used to store design state. This type
         of memory is present in certain configurable logic blocks (CLBs) and is distributed across the
         entire device. Distributed Memory represents the third largest number of bits.

       • Flip-Flops: Low capacity storage elements used to store design state. This type of memory
         is present in all configurable logic blocks (CLBs) and is distributed across the entire device.
         Flip-Flops represent the fourth largest number of bits.

       An extremely small number of additional memory bits exist as internal device control registers
       and state elements. Soft errors occurring in these areas can result in regional or device-wide
       interference that is referred to as a single-event functional interrupt (SEFI). Due to the small
       number of these memory bits, the frequency of SEFI events is considered negligible in this
       discussion, and these infrequent events are not addressed by the SEM controller.




Mitigation Approaches
       Soft error mitigation for design state in Block Memory, Distributed Memory, and Flip-Flops can
       be performed in the design itself, by applying standard techniques such as error detection and
       correction codes or redundancy. Soft errors in unused design state resources (those physically
       present in the device, but unused by the design) are ignored. Designers concerned about
       reliability must assess risk areas in the design and incorporate mitigation techniques for the
       design state as warranted.

       Soft error mitigation for the design function in Configuration Memory is performed using error
       detection and correction codes.




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       8

## p.9

                                                                                                   Chapter 2: Overview




       Configuration Memory is organized as an array of frames, much like a wide static RAM. In many
       device families, each frame is protected by ECC, with the entire array of frames protected by
       CRC in all device families. The two techniques are complementary; CRC is incredibly robust for
       error detection, while ECC provides high resolution of error location.

       The SEM controller builds upon the robust capability of the integrated logic by adding optional
       capability to classify Configuration Memory errors as either “essential” or “non-essential.” This
       leverages the fact that only a fraction of the Configuration Memory bits are essential to the
       proper operation of any specific design.

       Without error classification, all Configuration Memory errors must be considered “essential.”
       With error classification, most errors are assessed “non-essential” which eliminates false alarms
       and reduces the frequency of errors that require a potentially disruptive system-level mitigation
       response.

       Additionally, the SEM controller extends the built-in correction capability to accelerate error
       detection and provides the optional capability to handle multi-bit errors.




Reliability Estimation
       As a starting point, the specification for system reliability should highlight critical sections of
       the system design and provide a value for the required reliability of each subsection. Reliability
       requirements are typically expressed as failures in time (FIT), which is the number of design
       failures that can be expected in 109 hours (approximately 114,155 years).

       When more than one instance of a design is deployed, the probability of a soft error affecting
       any one of them increases proportionately. For example, if the design is shipped in 1,000 units
       of product, the nominal FIT across all deployed units is 1,000 times greater. This is an important
       consideration because the nominal FIT of the total deployment can grow large and can represent
       a service or maintenance burden.

       The nominal FIT of the total deployment is different from the probability of an individual unit
       being affected. Also, the probability of a specific unit incurring a second soft error is determined
       by the FIT of the individual design and not the deployment. This is an important consideration
       when assessing suitable soft error mitigation strategies for an application.

       The FIT associated with soft errors must not be confused with that of product life expectancy,
       which considers the replacement or physical repair of some part of a system.

       AMD device FIT data is reported in the Device Reliability Report (UG116). The data reveals the
       overall infrequency of soft errors.

             TIP: The failure rates involved are so small that most designs do not need to include any form of soft error
             mitigation.




PG187 (v3.1) July 22, 2026
                                                                                              Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                      9

## p.10

                                                                                           Chapter 2: Overview




       The contribution to FIT from flip-flops is negligible based on the flip-flop’s very low FIT and small
       quantity. However, this does not discount the importance of protecting the design state stored
       in flip-flops. If any state stored in flip-flops is highly important to design operation, the design
       must contain logic to detect, correct, and recover from soft errors in a manner appropriate to the
       application.

       The contribution to FIT from Distributed Memory and Block Memory can be large in designs
       where these resources are highly used. As previously noted, the FIT contribution can be
       substantially decreased by using soft error mitigation techniques in the design. For example,
       Block Memory resources include built-in error detection and correction circuits that can be
       used in certain Block Memory configurations. For all Block Memory and Distributed Memory
       configurations, soft error mitigation techniques can be applied using programmable logic
       resources.

       The contribution to FIT from Configuration Memory is large. Without using an error classification
       technique, all soft errors in Configuration Memory must be considered “essential,” and the
       resulting contribution to FIT eclipses all other sources combined.

       Use of error classification reduces the contribution to FIT by no longer considering most soft
       errors as failures; if a soft error has no effect, it can be corrected without any disruption.

       In designs requiring the highest level of reliability, classification of soft errors in Configuration
       Memory is essential. This capability is provided by the SEM controller.




Feature Summary
       The SEM controller can be generated in six different modes dependent on the design
       requirements:

       • Mitigation and Testing
       • Mitigation only
       • Detect and Testing
       • Detect only
       • Emulation
       • Monitoring only

       The mitigation modes, Mitigation and Testing and Mitigation only, enables error detection, error
       correction, and error classification (optional) functions. Error injection is not available in the
       Mitigation only mode.

       The next two modes, Detect and Testing and Detect only, enables error detection without the
       ability to correct or classify. Error injection is not available in Detect only mode.



PG187 (v3.1) July 22, 2026
                                                                                       Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                         10

## p.11

                                                                                                    Chapter 2: Overview




       The last two modes, Emulation and Monitoring only, enable you to use the SEM controller to
       assess and monitor your system behavior when a single event upset (SEU) event occurs without
       enabling the error detection, error correction, and error classification functions. Error injection is
       not available in the Monitoring only mode.

       For all the modes, the IP performs an initialization function that brings the integrated soft error
       detection capability of the FPGA into a known state after the FPGA enters the user mode. After
       this initialization, depending on the chosen mode, the SEM controller can either observe the
       integrated soft error detection status (mitigation and detect modes) or transition to Idle state
       where you can give commands to the IP through the Command or Monitor Interface (emulation
       and monitoring modes).

       In the mitigation modes, when an ECC or CRC error is detected, the SEM controller evaluates the
       situation to identify the Configuration Memory location involved.

       If the location can be identified, the SEM controller corrects the soft error. The correction
       method uses active partial reconfiguration to perform a localized correction of the Configuration
       Memory using a read-modify-write scheme. This method uses algorithms to identify the error in
       need of correction.

       The SEM controller optionally classifies the soft error as essential or non-essential using a lookup
       table. Information is fetched as needed during execution of error classification. This data is also
       provided by the implementation tools and stored outside the SEM controller.

             TIP: Although the out-of-the-box solution for error classification requires an external SPI flash to store the
             essential bits data, you can also implement the classification feature outside the IP by storing the essential
             bits data in the system memory and performing the look up based on the error location reported by the
             SEM controller Monitor/UART Interface.

       In the detect modes, when an ECC or CRC error is detected, the SEM controller evaluates the
       situation to identify the Configuration Memory location involved and reports it if possible. After
       the error detect report is completed, the IP transitions to idle.

       When the SEM controller is idle, it optionally accepts input from you to inject errors into the
       Configuration Memory (for Mitigation and Testing, Detect and Testing, and Emulation modes). In
       the Mitigation and Testing and Detect and Testing modes, this feature is useful for testing the
       integration of the SEM controller into a larger system design.

       In the Emulation mode, this feature is useful to evaluate the effects of SEU events on the
       system design. Using the error injection feature, system verification and validation engineers can
       construct test cases to ensure the complete system responds to soft error events as expected.

       In addition to error injection, there are other useful testing and debugging features provided in
       the Idle state including frame reads, configuration register reads, external memory reads, and
       frame address translations.




PG187 (v3.1) July 22, 2026
                                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                   11

## p.12

                                                                                                    Chapter 2: Overview




       Finally, there are two other types of error detection: Detect only and Diagnostic scan. These
       commands are issued to the SEM controller from the Idle state (independent of mode):

       • Detect Only: This command causes the SEM controller to continuously monitor the
         configuration memory until it detects an ECC or CRC error. After an error is detected, the
         SEM controller reports the error and goes to the Idle state. Unlike the mitigation mode, this
         type of monitoring does not include error correction.

       • Diagnostic Scan: This command causes the SEM controller to perform a single scan of the
         configuration memory and report all ECC errors that are detected. After completing a single
         pass, the SEM controller returns to the Idle state. The error detection mechanism used in
         this feature does not leverage the built-in error detection capability of the device. No error
         correction is performed in this type of scan.

       The SEM controller is most commonly used in the Mitigation and Testing mode in its default
       configuration as it enables SEU event detection and correction with the ability to inject errors,
       and has access to all the other convenience features in idle. Others might opt to migrate to the
       Mitigation only mode during production to disable any error injection capabilities.

       Other modes and features are targeted for systems that require advanced or user-controlled SEU
       mitigation solutions.

       One example of a mitigation strategy that requires a user-controlled mitigation solution is error
       logging with no correction. One method to implement this is by configuring the SEM controller in
       the Detect mode.

       For example, you could use the IP configured in Detect mode which automatically enables the
       SEM controller to perform Detect only scan right after it completes initialization. After an error
       is detected, you can take any action on the errors found (reconfigure the device, reset the logic,
       etc.) if you choose to.

       After detecting the first error or first uncorrectable error, you can issue a Diagnostic Scan of the
       device periodically to log all accumulative ECC errors resident on the device. The frame level ECC
       errors that are detected and logged can be used for off-line post processing.

             IMPORTANT! The Diagnostic Scan feature is not designed for mitigation purposes and should not be
             used for real-time mitigation. AMD does not guarantee the functionality of the FPGA if the device is
             left to accumulate errors in its configuration memory. The error detection latency for this feature is also
             significantly longer than the Detect or Mitigation modes, hence it should only be used for diagnostic
             purposes.




PG187 (v3.1) July 22, 2026
                                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                     12

## p.13

                                                                                          Chapter 2: Overview




Applications
       Although the SEM controller can operate autonomously, most applications use the solution
       with an application-level supervisory function. This supervisory function monitors the event
       reporting from the SEM controller and determines if additional actions are necessary (for
       example, reconfigure the device or reset the application).

       System designers are encouraged to carefully consider each design reliability requirements and
       system-level supervisory functions to make informed decisions.

       Is an error mitigation solution even required? If the SEM controller is required, what features
       should be used?

       When the SEM controller is the best choice for the application, AMD recommends that the SEM
       controller is used as provided, including the system-level design helper blocks for interfacing with
       external devices. However, these interfaces can be modified if required for the application.

             RECOMMENDED: AMD recommends integrating the SEM IP core as early as possible, ideally at the start
             of the project. For more information, see Integration and Validation.




Key Considerations for SEM IP Adoption
       This section is designed to assess whether the SEM IP helps meet the soft error mitigation goals
       of your product's deployment and what mitigation approach should be chosen. The concepts
       used in this section were covered in prior sections.

       There are two main considerations:

       • Understanding the soft error mitigation requirement for your design
       • What actions need to be taken if a soft error occurs


       Understanding the Soft Error Mitigation
       Requirement
       If the effects of soft errors are a concern for your product's deployment, each component in the
       system design usually needs a FIT budget. To calculate the FIT for an AMD FPGA, use the SEU
       FIT rate estimator available in the SEU lounge and see the XAPP472 SEU Estimator on how to
       use the FIT rate estimator.

       To calculate FIT for a deployment, at the minimum you need:

       • Target device



PG187 (v3.1) July 22, 2026
                                                                                      Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       13

## p.14

                                                                                         Chapter 2: Overview




       • Estimated number of the device to be deployed

       Besides providing the estimated FIT for the device, the estimator also predicts the number of
       soft errors expected for a given time frame.

       By using an implemented design, a more accurate estimation of the FIT is achieved. This is
       possible by entering the number of block RAM used, whether the block RAM ECC feature is
       employed to detect and correct soft errors, and the percentage of essential bits in the design.
       Essential bits are defined as configuration RAM bits that are used to define the function on the
       FPGA. If an essential bit is changed unintentionally by a soft error, it is possible that the function
       in the FPGA does not behave as intended.

       On the other hand, if a non-essential bit is changed, there is no impact to the function. The
       following steps determine the percentage of essential bits in a design:

       1. Set the following property in Vivado:
            set_property bitstream.seu.essentialbits yes [current_design]

       2. Regenerate the bitstream for your design.
       3. The essential bits percentage is printed in the Vivado Tcl console and consequently the
          Vivado log while the bitstream and essential bits data are being generated. Here is an
          example:

        Writing bitstream ./sem_ultrap_v3_1_example.bit...
        Creating bitstream...
        Writing bitstream ./sem_ultrap_v3_1_example.ebc...
        Creating essential bits data...
        This design has 707717 essential bits out of 143015456 total (0.49%).

       After a FIT estimation has been completed, it must be checked to determine if the FIT
       requirement for the deployment is met. Other design approaches might need to be implemented
       to reduce the FIT.

       If there is not a FIT target, then it is unclear what design changes (and trade-offs that come
       with them) need to be made to mitigate the soft error effects, including whether a deployment
       benefits from using the SEM IP. If that is the case, it is important to identify the benefits obtained
       using SEM IP before integrating it.


       Actions to Consider When a Soft Error Occurs
       The SEM IP can be configured to detect or detect and correct soft errors. Therefore,
       consideration must be given to the system-level actions, if any, that must be taken in reaction to
       soft errors. If no action is taken when a soft error is detected in a design, the benefits of having
       the SEM IP in the design should be assessed and understood. While this is a valid use case, the
       effects of soft errors on the design should be known and this mitigation approach should be well
       understood to ensure it meets the soft error mitigation goals.




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     14

## p.15

                                                                                               Chapter 2: Overview




             RECOMMENDED: When using the SEM IP in a design, it is strongly recommended to log the output of
             the Monitor interface.

       The following figure shows an example of a decision tree that iterates what a system could do
       when a soft error occurs. By understanding the possibilities and the system-level considerations,
       a decision can be made to determine whether or not to use the SEM IP in a design.

       Note: This diagram is provided as an example and it does not list all the possible considerations.




PG187 (v3.1) July 22, 2026
                                                                                          Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                         15

## p.16

                                                                                                                        Chapter 2: Overview




                                     Figure 1: Decision Tree When a Soft Error is Detected


                                                 Use SEM IP with correction and essential bit classification enabled.
                                                  Detects and corrects soft errors occurring in configuration RAM




                                                                   Has a soft error been detected?




                                                                                                                     Soft error
                                    Soft error corrected
                                                                                                               cannot be corrected
                                    (~99.7% of events)
                                                                                                                (< 0.3% of events)




     Upset was a non-essential
                                                      Upset was an essential bit
                   bit
                                                      (typically < 50% of events1)
     (typically > 50% of events1)




                                                    Consider Action Dependent on                          Consider Action Dependent on
       Error did not affect the
                                                               Design                                                Design
          design’s function
                                                             and System                                            and System



                       Error was transient but present on the device for some amount          Unclear what the error affected, but as it is not
                       of time and could affect the design’s functionality.                   corrected, it continues to be present in the device.

                       Possible options:                                                      Possible options:
                       · Internal reset on programmable logic design (or module)              · Reconfigure device
                       · Rely on other device or design-level detection of any                · Rely on other device or design-level
                            functional error rates                                                 detection of any function error rates
                       · Set alert to system and continue to operate until at a               · Set alert to system, and continue to operate
                            point where reset makes sense or until outside reset                   until at a point where reconfiguration makes
                            commanded                                                              sense
                       · Do nothing and log error                                             · Do nothing and log error
                       · Other actions (dependent on system design)                           · Other actions (dependent on system design)




                       Functional error rate for a full device is about 2 to 10% of             The design’s integrity maybe compromised
                        events. This is the typical percentage of configuration                   but only in about 2% to 10% of events.
                        memory bits that are critical to the function’s behavior.         After encountering an uncorrectable event, the SEM IP
                                                                                                 stops scanning for errors and soft errors
                                                                                            can accumulate on the device (as if SEM IP is not
                                                                                                                 present).
        Legend:
        1
         Percentages can be replaced with actual
        percentage of essential bits for a design.
                                                                                                                                          X20044-022218




PG187 (v3.1) July 22, 2026
                                                                                                                Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                        16

## p.17

                                                                                        Chapter 2: Overview




Partial Reconfiguration Support
       For UltraScale devices, SEM IP and Partial Reconfiguration (PR) are supported only when
       monolithic devices are used. When using stacked silicon interconnect (SSI) devices, SEM IP and
       PR are not supported.

       For UltraScale+ devices, SEM IP and Partial Reconfiguration is supported with both monolithic
       and SSI devices.

       Although the implementation of a design that contains SEM IP and Partial Reconfiguration is
       outside the scope of this document, the following can provide guidance: see Demonstration of
       Soft Error Mitigation IP and Partial Reconfiguration Capability on Monolithic Devices (XAPP1261).
       While XAPP1261 demonstrates compatibility of SEM IP and monolithic devices, the same
       guidance can be used for UltraScale+ SSI devices.




Encryption and Authentication Support
       In UltraScale devices, private key encryption of the bitstream using AES-GCM-256 (a self-
       authenticating AES algorithm) is supported with the SEM IP. Public key authentication using
       RSA-2048 is supported with the SEM IP.

       In UltraScale+ FPGAs, private key encryption of the bitstream using AES-GCM-256 (a self-
       authenticating AES algorithm) has been verified and is supported with the SEM IP. Public key
       authentication using RSA-2048 has also been verified and is supported with the SEM IP, in
       addition to support for AES encryption with key rolling.

       In UltraScale+ MPSoC, private key encryption of the bitstream using AES-GCM-256 (a self-
       authenticating AES algorithm) has been verified and is supported with the SEM IP. Public key
       authentication using RSA-4096 has also been verified and is supported with the SEM IP.




Unsupported Features
       The SEM controller does not operate on soft errors in Block Memory, Distributed Memory, or
       Flip-Flops. Soft error mitigation in these memory resources must be addressed by the user logic
       through preventive measures such as redundancy or error detection and correction codes.

       Other considerations when you are using the SEM controller in your design include:




PG187 (v3.1) July 22, 2026
                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     17

## p.18

                                                                                      Chapter 2: Overview




       • SEM controller initializes and manages the FPGA integrated silicon features for soft error
         mitigation and when included in a design, do not include any design constraints or options
         that would enable the built-in detection functions. For example, do not set POST_CRC,
         POST_CONFIG_CRC, or any other related constraints. Similarly, do not include options to
         modify GLUTMASK.
       • Software computed ECC and CRC values are not supported.
       • Design simulations that instantiate the controller are supported. However, it is not possible
         to observe the controller behaviors in simulation. Design simulation including the controller
         compiles, but the controller does not exit the initialization state. Hardware-based evaluation
         of the controller behaviors is required.
       • Use of SelectMAP persistence is not supported by the controller.
       • For UltraScale architecture, each device die or super logic region (SLR) requires a single
         instance of the SEM controller and ICAP. The ICAP must be placed in the primary/top
         physical location in that die. If another logic requires access of the configuration memory
         through the ICAP, the access of the ICAP must be MUXed and shared. Do NOT use
         BITSTREAM.Readback_ICAP_Select or ICAP_AUTO_SWITCH because these methods are
         used for switching between the top/bottom ICAP; they not MUX or share the ICAP with
         other logic.
       • The SEM controller does not operate when a golden or fallback bitstream is loaded by a
         configuration error and fallback condition from a SPI/BPI flash. See AR 67645.
       • If there are multiple logics accessing the configuration memory, an arbitration logic must be
         created to manage access to this memory. See ICAP Arbitration Interface.
       • The SEM IP was not developed nor tested for use in space radiation environments. Therefore
         AMD does not support or answer questions specific to the use of this IP in this environment.
         If you choose to use the SEM IP in space radiation environments, do so at your own risk.




Licensing and Ordering
       This AMD LogiCORE™ IP module is provided at no additional cost with the AMD Vivado™
       Design Suite under the terms of the End User License.

       This AMD LogiCORE™ IP module is provided under the terms of the Core License Agreement.
       The module is shipped as part of the AMD Vivado™ Design Suite. For full access to all core
       functionalities in simulation and in hardware, you must purchase a license for the core. To
       generate a full license, visit the product licensing web page. Evaluation licenses and hardware
       timeout licenses might be available for this core. Contact your local sales representative for
       information about pricing and availability.




PG187 (v3.1) July 22, 2026
                                                                                 Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    18
