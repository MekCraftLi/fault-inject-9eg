# M2 Specification and Ports (PG187 Ch3)

> Extracted from PG187 v3.1. Usage-relevant chapters only. Page numbers are the printed page numbers of the manual, usable for citation.

## p.19

                                                                              Chapter 3: Product Specification




                                                                                           Chapter 3


Product Specification
       This chapter contains the specification of the AMD LogiCORE™ IP UltraScale architecture SEM
       controller. This configurable controller for mitigation of soft errors in configuration memory also
       comes with a system-level example design showing use of the controller in a system.




Features
       The SEM controller is device dependent and includes the following features:

       • Six IP modes to align with your SEU mitigation goals:
          ○   Mitigation and Testing

          ○   Mitigation only

          ○   Detect and Testing

          ○   Detect only

          ○   Emulation

          ○   Monitoring only

       • Features specific to mitigation modes:
          ○   Integration of silicon features to leverage built-in error detection capability for mitigation
              modes.
          ○   Implementation of error correction capability to support correction of soft errors.

          ○   ECC algorithm-based correction that supports correction of configuration memory frames
              with up to 4-bit errors.
          ○   Minimal latency in detecting and correcting multi-bit errors due to a single SEU event that
              is spread across adjacent frames.
          ○   Implementation of error classification capability to determine if corrected errors have
              affected configuration memory in locations essential to the function of the design.
          ○   Provision for error injection to support verification of the controller and evaluation of
              applications of the controller.




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                         19

## p.20

                                                                                       Chapter 3: Product Specification




           ○   Provision to command the SEM controller to perform Detect only monitoring of soft errors.
               In this state, the SEM controller continuously monitors the configuration memory until it
               detects an error. After an error is detected, the SEM controller reports the error and goes
               to the Idle state. This command does not include error correction.
       • Variety of debug and test features during Idle:
           ○   Configuration frame reads (Query command).

                         RECOMMENDED: AMD recommends reading configuration frame before and after error injection
                         to filter out mask bits and set expectations of IP behavior.

           ○   Configuration register reads (Peek command).

           ○   Frame address translation (Translate command) translates the configuration of the
               Physical Frame Address (PFA) to the Linear Frame Address (LFA) and vice-versa.
           ○   External SPI flash memory reads (Xmem command) available when Error Classification
               feature is enabled.
       • Option to continuously monitor and report errors without performing error correction (Detect
         modes and Detect only command). In this state, the SEM controller transitions to Idle state
         when it detects and reports the first error it encounters.
       • Provision to command the SEM controller to perform a Diagnostic Scan. In this state, the SEM
         controller performs a single scan of the configuration memory and reports all detected ECC
         errors. After completing a single pass of the configuration memory, the SEM controller returns
         to the Idle state. The error detection mechanism used in this feature does not leverage the
         built-in error detection capability of the device. Error correction is not performed in this type
         of scan.
       • SPI flash master helper block provides an interface between the controller and external
         storage. This is required when the controller is configured to perform error classification.
       • UART helper block provides an interface between the controller and an external processor for
         ease of use when logging the controller status and performing error injection.
       • Flexibility to control the location of the helper blocks and configuration primitives to be in the
         IP boundary or example design.
       • ICAP arbitration interface to ease sharing of ICAP with other blocks and enable safe hand-off.

       The following table summarizes the features of each of the modes.

       Table 1: Mode Features

                                                                        Modes
               Features           Mitigation    Mitigation   Detect and
                                                                        Detect Only          Emulation    Monitoring
                                  and Testing     Only        Testing
        IP state after               OBSV          OBSV        DETECT           DETECT          IDLE          IDLE
        initialization
        Correction (Repair)           Yes           Yes          N/A             N/A             N/A          N/A
        Classification              Optional     Optional        N/A             N/A             N/A          N/A




PG187 (v3.1) July 22, 2026
                                                                                              Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                               20

## p.21

                                                                                     Chapter 3: Product Specification




       Table 1: Mode Features (cont'd)

                                                                     Modes
              Features           Mitigation    Mitigation   Detect and
                                                                       Detect Only         Emulation     Monitoring
                                 and Testing     Only        Testing
        Error injection              Yes           N/A         Yes             N/A             Yes              N/A
        Debugging features:          Yes           Yes         Yes             Yes             Yes              Yes
        •   Transition to Idle
            state
        •   Configuration
            frames and
            register reads
        •   External memory
            reads
        •   Address
            translations
        On-demand detect             Yes           Yes         Yes             Yes             Yes              Yes
        features:
        •   Detect only
        •   Diagnostic scan


       The following table lists all the supported devices and the maximum number of configuration
       frames it scans, which is also equivalent to the maximum number of linear frames that is reported
       by the Status command (MF {8-digit hex value}).

       Table 2: Maximum Number of Configuration Frames

                                 Device                               MF (Dec)                       MF (Hex)
                  UltraScale                   XCKU035                 26179                         00006643
                                               XCKU040                 26179                         00006643
                                               XCKU060                 37651                         00009313
                                               XCKU085                 37651                         00009313
                                               XCKU095                 54559                         0000D51F
                                               XCKU115                 37651                         00009313
                                               XCVU065                 37706                         0000934A
                                               XCVU080                 54559                         0000D51F
                                               XCVU095                 54559                         0000D51F
                                               XCVU125                 37706                         0000934A
                                               XCVU160                 37706                         0000934A
                                               XCVU190                 37706                         0000934A
                                               XCVU440                 78555                         000132DB




PG187 (v3.1) July 22, 2026
                                                                                            Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                21

## p.22

                                                                             Chapter 3: Product Specification




       Table 2: Maximum Number of Configuration Frames (cont'd)

                             Device                               MF (Dec)                 MF (Hex)
               UltraScale+                XCZU1EG                   5684                    00001634
                                          XCZU1CG                   5684                    00001634
                                         XQZU55DR                   40794                   00009F5A
                                         XQZU57DR                   40794                   00009F5A
                                         XQZU65DR                   40794                   00009F5A
                                         XQZU67DR                   40794                   00009F5A
                                          XCKU15P                   75283                   00012613
                                          XCVU3P                    56601                   0000DD19
                                          XCVU5P                    56601                   0000DD19
                                          XCVU7P                    56601                   0000DD19
                                          XCVU9P                    56601                   0000DD19
                                          XCVU11P                   61963                   0000F20B
                                          XCVU13P                   61963                   0000F20B
                                          XCVU27P                   61963                   0000F20B
                                          XCVU29P                   61963                   0000F20B
                                          XCVU31P                   61929                   0000F1E9
                                          XCVU33P                   61929                   0000F1E9
                                       XCVU35P (SLR0)               61929                   0000F1E9
                                       XCVU35P (SLR1)               61963                   0000F20B
                                       XCVU37P (SLR0)               61929                   0000F1E9
                                   XCVU37P (SLR1 and SLR2)          61963                   0000F20B
                                       XCVU45P (SLR0)               61929                   0000F1E9
                                       XCVU45P (SLR1)               61963                   0000F20B
                                       XCVU47P (SLR0)               61929                   0000F1E9
                                   XCVU47P (SLR1 and SLR2)          61963                   0000F20B
                                           XCZU1                    10373                   00002885
                                           XCZU2                    10373                   00002885
                                           XCZU3                    10373                   00002885
                                           XCZU4                    17907                   000045F3
                                           XCZU5                    17907                   000045F3
                                           XCZU6                    48054                   0000BBB6
                                           XCZU7                    44273                   0000ACF1
                                           XCZU9                    48054                   0000BBB6
                                           XCZU11                   49127                   0000BFE7
                                           XCZU15                   57532                   0000E0BC
                                           XCZU17                   75283                   00012613




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    22

## p.23

                                                                             Chapter 3: Product Specification




       Table 2: Maximum Number of Configuration Frames (cont'd)

                                  Device                          MF (Dec)                 MF (Hex)
          UltraScale+ (continued)               XCZU29DR            68119                   00010A17
                                                XCZU46DR            68119                   00010A17
                                                XCZU47DR            68119                   00010A17
                                                XCZU48DR            68119                   00010A17
                                                XCZU49DR            68119                   00010A17
                                               U55N (SLR1)          61963                   0000F20B
                                               U55N (SLR0)          61929                   0000F1E9
                                           U55C (SLR1 and SLR2)     61963                   0000F20B
                                               U55C (SLR0)          61929                   0000F1E9
                                      XCVU57P (SLR1 and SLR2)       61963                   0000F20B
                                             XCVU57P (SLR0)         61929                   0000F1E9
                                                XCVU19P            122412                   0001DE2C
                                                XCVU15P            122412                   0001DE2C
                                                XCVU23P            130547                   0001FDF3
                                                XCKU19P            130547                   0001FDF3
                                                  XCK26             17907                   000045F3
                                                 XCUX35            130547                   0001FDF3
                                                XCAU25P             31287                   00007A37
                                                XCAU20P             31287                   00007A37
                                                XCAU15P             31287                   00007A37
                                                XCAU10P             31287                   00007A37
                                                 XCAU7P             10373                   00002885
                                                 XCKU3P             31287                   00007A37
                                                 XCKU5P             31287                   00007A37
            Spartan UltraScale+                 XCSU10P             2544                    000009F0
                                                XCSU25P             2544                    000009F0
                                                XCSU35P             2544                    000009F0
                                                X*SU200P            14340                   00003804




Standards
       No standards compliance or certification testing is defined. The SEM controller is exposed to a
       beam of accelerated particles as part of an extensive hardware validation process.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                    23

## p.24

                                                                            Chapter 3: Product Specification




Performance
       Performance metrics for the SEM controller are derived from silicon specifications and direct
       measurement, and are for budgetary purposes only. Actual performance might vary.


       Maximum Frequencies
       The maximum frequency of operation of the SEM controller is not guaranteed. In no case can
       the maximum frequency of operation exceed the ICAP FMax specified in the relevant device data
       sheet as configuration interface AC timing parameter FICAPCK. The following table provides a
       summary of ICAP FMax values.

       Table 3: ICAP Maximum Frequencies

                                     Device                                        ICAP FMax (MHz)
        UltraScale                        Kintex                           200
                                          Virtex                           200
                                          Kintex SSI                       200
                                          Virtex SSI                       200
                                          All Devices (0.9V, -1L)          175
        UltraScale+                       Kintex/Artix/Spartan             200
                                          Virtex                           200
                                          Virtex SSI                       125
                                          AMD Zynq™ UltraScale+ devices    200
                                          All Devices (0.72V, -1L, -2L)    150


       Other maximum frequency limitations might apply. For more details on determining the
       maximum frequency of operation for the SEM controller, see System Clock Interface.


       Solution Reliability
       The system-level design example is analyzed in the following section to provide an estimate
       of the FIT of the solution itself, as implemented in the FPGA. This analysis method is also
       appropriate for generating estimates of other circuits implemented in the FPGA.

       In this analysis, all features are considered enabled with all signals brought to I/O pins. Virtual
       Input Output (VIO) core is specifically excluded from analysis, as it is unlikely a production
       design includes this interactive debug and experimentation capability. As a result, the estimate
       represents an upper bound.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                       24

## p.25

                                                                              Chapter 3: Product Specification




       To calculate the reliability estimation of a design (including SEM IP), use the pre-design
       (spreadsheet-based) SEU FIT estimation tool. The maximum estimated FIT rate for the SEM
       IP solution (with all features enabled including all of the helper blocks) is in the following table.

       Table 4: Maximum Estimated FIT Rate

                                  Device                                           FIT
        UltraScale Monolithic devices                                               9
        UltraScale KU115 (SSI example)                                              23
        UltraScale+ Monolithic devices                                              3
        UltraScale+ SSI devices                                                     6


       The estimations above includes the contribution of the configuration RAM and block RAM used
       by the SEM controller and its system-level design example.


       Solution Latency
       The error mitigation latency of the solution is defined as the total time that elapses between
       the creation of an error condition and the conclusion of the mitigation process. The mitigation
       process consists of detection, correction, and classification.

       Estimation Data
       The solution behaviors are based on the processing of FPGA configuration memory frames.
       Single-bit errors always reside in a single frame. Generally, an N -bit error can be present in
       several ways, ranging from one frame containing all bit errors, to N frames each containing 1-bit
       error. When multiple frames are affected by an error, the sequence of detection, correction, and
       classification is repeated for each affected frame.

       The solution properly mitigates an arbitrary workload of errors. The error mitigation latency
       estimation of an arbitrary workload is complex. This section focuses on the common case
       involving a single frame, but provides insight into the controller behavior to aid in understanding
       other scenarios.

       Start-Up Latency
       Start-up latency is the delay between the end of FPGA configuration and the completion of the
       controller initialization, as marked by entry into the Observation state. This latency is a function
       of the FPGA size (frame count) and the solution clock frequency.

       The start-up latency is incurred only once. It is not part of the mitigation process. The following
       tables show start-up latency, decomposed into sub-steps of boot and initialization.




PG187 (v3.1) July 22, 2026
                                                                                        Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                         25

## p.26

                                                                                          Chapter 3: Product Specification




       Table 5: Maximum Start-up Latency at ICAP FMax for UltraScale Devices

                                                                     Boot Time at ICAP FMax         Initialization Time at
                                 Device
                                                                             (ms)                       ICAP FMax (ms)
        UltraScale                              XCKU035                          127                            52
                                                XCKU0401                         127                            52
                                                XCKU060                          127                            75
                                                XCKU085                          127                            75
                                                XCKU095                          127                           109
                                                XCKU115                          127                            75
                                                XCVU065                          127                            75
                                                XCVU080                          127                           109
                                                XCVU095                          127                           109
                                                XCVU125                          127                            75
                                                XCVU160                          127                            75
                                                XCVU190                          127                            75
                                                XCVU440                          127                           156
        Notes:
        1.   Measured in hardware. Data for other devices in this architecture are extrapolated based on this measurement




PG187 (v3.1) July 22, 2026
                                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                      26

## p.27

                                                                           Chapter 3: Product Specification




       Table 6: Maximum Start-up Latency at ICAP FMax for UltraScale+ Devices

                                                           Boot Time at ICAP FMax   Initialization Time at
                             Device
                                                                   (ms)                 ICAP FMax (ms)
        UltraScale+                       XCKU3P                     127                      46
                                          XCKU5P                     127                      46
                                          XCKU9P                     127                      71
                                         XCKU11P                     127                      73
                                         XCKU13P                     127                      85
                                         XCKU15P                     127                     111
                                         XCVU3P1                     127                      84
                                          XCVU5P                     204                     137
                                          XCVU7P                     204                     137
                                         XCVU9P1                     204                     137
                                         XCVU11P                     204                     150
                                         XCVU13P                     204                     153
                                         XCVU27P                     204                     150
                                         XCVU29P                     204                     150
                                         XCVU31P                     127                      97
                                         XCVU33P                     127                      97
                                         XCVU35P                     204                     150
                                         XCVU37P                     204                     150
                                         XCVU45P                     204                     150
                                         XCVU47P                     204                     150
                                          XCZU1                      127                      16
                                          XCZU2                      127                      16
                                          XCZU3                      127                      16
                                          XCZU4                      127                      27
                                          XCZU5                      127                      27
                                          XCZU6                      127                      71
                                          XCZU7                      127                      66
                                          XCZU9                      127                      71
                                          XCZU11                     127                      73
                                          XCZU15                     127                      85
                                          XCZU17                     127                     111
                                          XCZU19                     127                     111




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                   27

## p.28

                                                                                          Chapter 3: Product Specification




       Table 6: Maximum Start-up Latency at ICAP FMax for UltraScale+ Devices (cont'd)

                                                                     Boot Time at ICAP FMax          Initialization Time at
                                  Device
                                                                             (ms)                        ICAP FMax (ms)
        UltraScale+ (Continued)                XCZU21DR                          127                            106
                                               XCZU25DR                          127                            106
                                               XCZU27DR                          127                            106
                                               XCZU28DR                          127                            106
                                               XCZU29DR                          127                            106
                                               XCZU46DR                          127                            106
                                               XCZU47DR                          127                            106
                                               XCZU48DR                          127                            106
                                               XCZU49DR                          127                            106
                                                  U55N                           204                            150
                                                  U55C                           204                            150
                                                XCVU57P                          204                            150
                                                XCVU19P                          204                            153
                                                XCVU15P                          204                            153
                                                XCVU23P                          127                            97
                                                 XCK26                           127                            27
                                                 XCUX35                          127                            97
                                                XCAU25P                          127                            46
                                                XCAU20P                          127                            46
                                                XCAU15P                          127                            46
                                                XCAU10P                          1272                           46
                                                 XCAU7P                          127                            16
        Spartan UltraScale+                     XCSU10P                          127                             5
                                                XCSU25P                          127                             5
                                                XCSU35P                          127                             5
                                                X*SU200P                         127                            16
        Notes:
        1.   Measured in hardware. Data for other devices in this architecture are extrapolated based on this measurement.


       The start-up latency is the sum of the boot and initialization latency. The start-up latency at
       the actual frequency of operation can be estimated using data from the previous tables, and the
       following equation.

                                                Equation 1: Start-Up Latency




PG187 (v3.1) July 22, 2026
                                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                       28

## p.29

                                                                                          Chapter 3: Product Specification




       Error Detection Latency
       Error detection latency is the major component of the total error mitigation latency. Error
       detection latency is a function of the FPGA size (frame count) and the solution clock frequency.
       It is also a function of the type of error and the relative position of the error with respect to the
       position of the silicon readback process.

       The following tables illustrate IP error detection time. These numbers are only applicable when
       the IP is in the mitigation mode (detect and correct), detect mode, and detect only state.

       Table 7: Maximum IP Error Detection Times at ICAP FMax for UltraScale Devices

                                                                                           Detection Time at ICAP FMax
                                           Device
                                                                                                      (ms)
        UltraScale                                             XCKU035                                     22
                                                               XCKU0401                                    22
                                                               XCKU060                                     30
                                                               XCKU085                                     30
                                                               XCKU095                                     41
                                                               XCKU115                                     30
                                                               XCVU065                                     30
                                                               XCVU080                                     41
                                                               XCVU095                                     41
                                                               XCVU125                                     30
                                                               XCVU160                                     30
                                                               XCVU190                                     30
                                                               XCVU440                                     58
        Notes:
        1.   Measured in hardware. Data for other devices in this architecture are extrapolated based on this measurement.




PG187 (v3.1) July 22, 2026
                                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                       29

## p.30

                                                                         Chapter 3: Product Specification




       Table 8: Maximum IP Error Detection Times at ICAP FMax for UltraScale+ Devices

                                                                         Detection Time at ICAP FMax
                                     Device
                                                                                    (ms)
        UltraScale+                                   XCKU3P                           19
                                                      XCKU5P                           19
                                                      XCKU9P                           28
                                                      XCKU11P                          29
                                                      XCKU13P                          33
                                                      XCKU15P                          42
                                                      XCVU3P1                          32
                                                      XCVU5P                           52
                                                      XCVU7P                           52
                                                      XCVU9P1                          52
                                                      XCVU11P                          57
                                                      XCVU13P                          57
                                                      XCVU27P                          57
                                                      XCVU29P                          57
                                                      XCVU31P                          37
                                                      XCVU33P                          37
                                                      XCVU35P                          57
                                                      XCVU37P                          57
                                                      XCVU45P                          57
                                                      XCVU47P                          57
                                                       XCZU1                           9
                                                       XCZU2                           9
                                                       XCZU3                           9
                                                       XCZU4                           13
                                                       XCZU5                           13
                                                       XCZU6                           28
                                                       XCZU7                           26
                                                       XCZU9                           28
                                                      XCZU11                           29
                                                      XCZU15                           33
                                                      XCZU17                           42
                                                      XCZU19                           42




PG187 (v3.1) July 22, 2026
                                                                                Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                 30

## p.31

                                                                                          Chapter 3: Product Specification




       Table 8: Maximum IP Error Detection Times at ICAP FMax for UltraScale+ Devices
       (cont'd)

                                                                                           Detection Time at ICAP FMax
                                           Device
                                                                                                      (ms)
        UltraScale+ (Continued)                                XCZU21DR                                    40
                                                               XCZU25DR                                    40
                                                               XCZU27DR                                    40
                                                               XCZU28DR                                    40
                                                               XCZU29DR                                    40
                                                               XCZU46DR                                    40
                                                               XCZU47DR                                    40
                                                               XCZU48DR                                    40
                                                               XCZU49DR                                    40
                                                                 U55N                                      57
                                                                 U55C                                      57
                                                               XCVU57P                                     57
                                                               XCVU19P                                     57
                                                               XCVU15P                                     57
                                                               XCVU23P                                     37
                                                                 XCK26                                     13
                                                                XCUX35                                     37
                                                               XCAU25P                                     19
                                                               XCAU20P                                     19
                                                               XCAU15P                                     19
                                                               XCAU10P                                     19
                                                                XCAU7P                                      9
        Spartan UltraScale+                                    XCSU10P                                      3
                                                               XCSU25P                                      3
                                                               XCSU35P                                      3
                                                               X*SU200P                                     9
        Notes:
        1.   Measured in hardware. Data for other devices in this architecture are extrapolated based on this measurement.


       The IP error detection time for the target device, at the actual frequency of operation, can be
       estimated using data from the previous tables and the following equation.

                                               Equation 2: Detection Latency




       The error detection latency can be bounded as follows:




PG187 (v3.1) July 22, 2026
                                                                                                   Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                       31

## p.32

                                                                                              Chapter 3: Product Specification




       • Maximum error detection latency for detection by ECC is DetectionTimeACTUAL
       • Absolute maximum error detection latency for detection by CRC alone is 2.0 ×
         DetectionTimeACTUAL

       In the case of multi-bit errors caused by a single SEU event that spread across four adjacent
       frames, the SEM controller algorithm has been optimized to reduce the detection time of the
       errors in the subsequent frames to the minimum. This algorithm enables the controller to detect
       and correct up to 16-bit errors across four adjacent frames in a single pass. The worst case
       accumulative detection time for multi-bit errors is to multiply the number of single-bit error with
       the worst case detection time for a single-bit error.

       The error detection latency when using the Diagnostic Scan feature is significantly larger than
       the mitigation mode, detect mode, or detect only scan and is dependent on the device, number
       of errors detected, and the actual frequency of operation.

       For example, if a Diagnostic Scan is performed on a KU040 device that has three errors resident
       in its configuration memory using a 90 MHz clock, it takes 70 seconds to scan and report all
       errors.

       Error Correction Latency
       After detecting an error, the solution attempts correction. Errors are correctable depending
       on the selected correction mode and error type. The following table provides error correction
       latency for a configuration frame upset, assuming no throttling on the Monitor Interface.

       Table 9: Error Correction Latency, No Throttling on Monitor Interface

                                                                                                         Error Correction
                     Device                 Correction Mode                   Correctability           Latency at ICAP_FMax
                                                                                                               (µs)
        UltraScale                                 Repair              Correctable1                             412
                                                                       Uncorrectable                            212
                                                     Any               CRC-only (Uncorrectable)                  9
        UltraScale+ Monolithic                     Repair              Correctable1                             44 3
                                                                       Uncorrectable                            22 3
                                                     Any               CRC-only (Uncorrectable)                  9
        UltraScale+ SSI                            Repair              Correctable1                             994
                                                                       Uncorrectable                            384
                                                     Any               CRC-only (Uncorrectable)                 15
        Notes:
        1.   IP could correct up to four bits of error in frame depending on its physical adjacency.
        2.   Measured in hardware for XCKU040 device.
        3.   Measured in hardware for XCVU3P device.
        4.   Measured in hardware for XCVU9P device.




PG187 (v3.1) July 22, 2026
                                                                                                       Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                     32

## p.33

                                                                              Chapter 3: Product Specification




       The error correction latency at the actual frequency of operation can be estimated using data
       from the previous table and the following equation.

                                             Equation 3: Correction Latency




       Error Classification Latency
       After attempting correction of an error, the solution classifies the error. The classification result
       depends on the correction mode, error type, error location, and selected classification mode. The
       following table provides error classification latency for a configuration frame upset, assuming no
       throttling on the Monitor Interface.

       Table 10: Error Classification Latency, No Throttling on Monitor Interface

                                                                                       Error Classification
                                         Errors in Frame
              Device Family                                   Classification Mode     Latency at ICAP_FMax
                                         (Correctability)
                                                                                               (µs)
        UltraScale                   Correctable                    Enabled                    1851
                                     Uncorrectable                    Any                       51
        UltraScale+ Monolithic       Correctable                    Enabled                    1542
                                     Uncorrectable                    Any                       52
        UltraScale+ SSI              Correctable                    Enabled                    2473
                                     Uncorrectable                    Any                       303
        Notes:
        1.   Measured in hardware for XCKU040 device.
        2.   Measured in hardware for XCVU3P device.
        3.   Measured in hardware for XCVU9P device.


       The error classification latency at the actual frequency of operation can be estimated using data
       from the previous table and the following equation.

                                           Equation 4: Classification Latency




       Error Injection Latency
       The following table provides error injection latency for a 1-bit configuration frame upset,
       assuming no throttling on the Monitor Interface.




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                     33

## p.34

                                                                                Chapter 3: Product Specification




       Table 11: Error Injection Latency When Using Linear Frame Addressing, No Throttling
       on Monitor Interface

                               Device Family                     Error Injection Latency at ICAP_FMax (µs)
        UltraScale KU040                                                             501
        UltraScale+ VU3P                                                             811
        UltraScale+ SSI VU9P                                                        1641
        Notes:
        1.   Measured in hardware.


       The error injection latency value given in the previous table changes based on the clock
       frequency and the number of the configuration frame in the device.

       Sources of Additional Latency
       It is highly desirable to avoid throttling on the Monitor Interface, because it increases the total
       error mitigation latency:

       • After an attempted error correction, but before exiting the Error Correction state (at which
         time the status_uncorrectable flag is updated), the controller issues a detection and
         correction report through the Monitor Interface. If the UART helper block transmit FIFO
         becomes full during this report generation, the controller dwells in this state until it has
         written the entire report into the UART helper block transmit FIFO. When this happens, the
         error correction latency increases.
       • After classifying an error, but before exiting the Error Classification state (at which time the
         status_essential flag is updated), the controller issues a classification report through
         the Monitor Interface. If the UART helper block transmit FIFO becomes full during this
         report generation, the controller dwells in this state until it has written the entire report into
         the UART helper block transmit FIFO. When this happens, the error classification latency
         increases.

       For helper blocks or peripherals where the potential bottleneck is a concern, it can be mitigated.
       This is accomplished by adjusting the transmit FIFO size to accommodate the longest burst
       of status messages that are anticipated so that the transmit FIFO never goes full during error
       mitigation.

       If a transmit FIFO full condition does occur, the increase in the total error mitigation latency is
       roughly estimated as shown in the following equation.

                                               Equation 5: Additional Latency




       In the previous equation, MessageLength – BufferDepth is in message bytes, and the
       Transmission Rate is in bytes per unit of time.




PG187 (v3.1) July 22, 2026
                                                                                       Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        34

## p.35

                                                                             Chapter 3: Product Specification




       Performing error injection using Linear Frame Addressing also adds additional latency because
       the controller needs to first translate this address to a Physical Frame Address. The latency for
       this translation is also dependent on where the error occurred—the larger the address, the longer
       it takes to translate.


       Sample Latency Estimation
       The first sample estimation illustrates the calculation of error mitigation latency for a single-bit
       error by the solution implemented in an XCKU40 device with a 90 MHz clock. The solution
       is configured for the Mitigation and Testing mode with error classification disabled. The initial
       assumption is that no throttling occurs on the Monitor Interface.

                                         Equation 6: Detection Latency




                                        Equation 7: Correction Latency




                                      Equation 8: Classification Latency




                                        Equation 9: Mitigation Latency



       The final sample estimation illustrates an assessment of the additional latency that would result
       from throttling on the Monitor Interface. Assume the message length in both the first and second
       samples is approximately 80 bytes, but the buffer depth of the UART helper block is 32 bytes.
       Further, the UART helper block has been modified to raise the bit rate from 9,600 baud to
       460,800 baud. The standard 8-N-1 protocol used requires 10-bit times on the serial link to
       transmit a 1-byte payload:

                                        Equation 10: Additional Latency




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                        35

## p.36

                                                                                            Chapter 3: Product Specification




       Throughput
       The throughput metrics of the SEM controller are not specified.


       Power
       The power metrics of the SEM controller are not specified.




Resource Utilization
       Resource usage metrics for the SEM controller are derived from post-synthesis reports and are
       for budgetary purposes only. Actual resource usage might vary.

       Table 12: Device Utilization – Monolithic Kintex and Virtex UltraScale and UltraScale+
       Devices (Non-SSI)12

                            IP Core
             Device       Configuratio          LUTs               FFs              I/Os         Block RAMs           DSP48
                               n
        UltraScale (All   Complete               425               490               59            4 RAMB36               1
        devices)          solution in
                          Mitigation and
                          Testing mode
                          with no
                          optional
                          features.
        UltraScale+       Complete               430               530               64            4 RAMB36               1
        Monolithic (All   solution in
        devices)          Mitigation and
                          Testing mode
                          with no
                          optional
                          features.
        Notes:
        1.   The complete solution is the SEM controller and the logic included within the support wrapper hierarchy, which are
             intended to be used together. The IP is configured to its default AMD Vivado IDE option where the mode is set to
             Mitigation and Testing and error classification is disabled.
        2.   The Vivado Design Suite debug feature IPs delivered in the top-level example design is not included. Using the Vivado
             Design Suite debug feature increases LUTs/FFs, but decreases I/Os.




PG187 (v3.1) July 22, 2026
                                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                            36

## p.37

                                                                                             Chapter 3: Product Specification




       Table 13: Device Utilization – Multi-SLR UltraScale and UltraScale+ Devices (SSI)12

                            IP Core
             Device       Configuratio           LUTs              FFs               I/Os         Block RAMs            DSP48
                               n
        KU115             Complete               1,060             1,280              70          8 RAMB36 and             2
                          solution in                                                               2 RAMB18
                          Mitigation and
                          Testing mode
                          with no
                          optional
                          features.
        VU9P              Complete                514               653               66            6 RAMB36               1
                          solution in
                          Mitigation and
                          Testing mode
                          with no
                          optional
                          features.
        Notes:
        1.   The complete solution is the SEM controller and the logic included within the support wrapper hierarchy, which
             are intended to be used together. The IP is configured to its default Vivado IDE option where the mode is set to
             Mitigation and Testing and error classification is disabled.
        2.   The Vivado Design Suite debug feature IPs delivered in the top-level example design is not included. Using the Vivado
             Design Suite debug feature increases LUTs/FFs, but decreases I/Os.




Port Descriptions
       The SEM controller is the kernel of the Soft Error Mitigation solution. When integrating the
       controller into a design, AMD recommends that the SEM controller is used as provided, including
       the system-level design that includes configuration primitives, UART, and SPI flash master helper
       blocks when relevant.

       The following figure shows the SEM controller and the system-level example design ports for
       all UltraScale and monolithic UltraScale+ devices. Shading indicates port groups that only exist
       when error classification is enabled. Unless indicated, ports are available at the core and all levels
       of the example design hierarchy (see Figure 24: Example Design Block Diagram for Non-SSI
       Devices).




PG187 (v3.1) July 22, 2026
                                                                                                      Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                          37

## p.38

                                                                                                         Chapter 3: Product Specification




           Figure 2: SEM Controller Ports for UltraScale and Monolithic UltraScale+ Devices

                                            command_strobe                         status_heartbeat
                        Command                                                  status_initialization
                         Interface          command_code[w:0]3
                                            command_busy                         status_observation
                                                                                                                    Status
                                                                                   status_correction              Interface
                                            icap_o[31:0]
                                                                               status_classification
                                            icap_clk                                status_injection
                                                                                 status_detect_only
                                            icap_csib
                           ICAP                                              status_diagnostic_scan
                        Interface 1         icap_rdwrb                         status_uncorrectable
                                                                                    status_essential
                                            icap_i[31:0]

                                            icap_prerror                         monitor_txdata[7:0]
                                                                                     monitor_txwrite
                                            icap_prdone                                                             Monitor
                                                                                       monitor_txfull             Interface 1
                                            icap_avail                           monitor_rxdata[7:0]
                                                                                     monitor_rxread
                     Master Clock           clk
                      Interface 2                                                  monitor_rxempty

                                            fecc_eccerrornotsingle                            uart_tx                UART
                                                                                                                  Interface 2
                                            fecc_endofscan                                    uart_rx

                                            fecc_eccerrorsingle
                     FRAME_ECC                                                      fetch_txdata[7:0]
                      Interface             fecc_crcerror
                                                                                        fetch_txwrite
                                            fecc_endofframe
                                                                                          fetch_txfull               Fetch
                                            fecc_far[w:0]4                                                        Interface 1
                                                                                    fetch_rxdata[7:0]
                                            fecc_farsel[1:0]
                                                                                        fetch_rxread

                                             cap_gnt                                  fetch_rxempty
                          ICAP
                       Arbitration          cap_rel                               fetch_tbladdr[31:0]
                        Interface
                                             cap_req
                                                                                                spi_c
                                            aux_error_cr_ne                                     spi_d              Master SPI
                        Auxiliary                                                                                     Flash
                        Interface           aux_error_cr_es                                   spi_s_n              Interface 2
                                            aux_error_uc                                        spi_q
                 Legend:
                 1
                   Ports only available on the SEM controller.
                 2
                   Ports on the system-level example design solution.
                 3
                   command_code port width depends on target architecture. For UltraScale devices, the port width is
                 40 and for all other architecture, it is 44.
                 4
                   fecc_far port width depends on target architecture. For UltraScale devices, the port width is 26 and
                 for all other architecture it is 27.

                                                                                                                                X16280-012617




       The following figure shows the SEM controller and the system-level example design ports for
       UltraScale+ SSI devices. Shading indicates port groups that only exist when error classification
       is enabled. Unless indicated, ports are available at the core and all levels of the example design
       hierarchy (see Figure 24: Example Design Block Diagram for Non-SSI Devices).




PG187 (v3.1) July 22, 2026
                                                                                                                Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                          38

## p.39

                                                                                                         Chapter 3: Product Specification




                           Figure 3: SEM Controller Ports for UltraScale+ SSI Devices

                                             command_strobe                   slr#_status_heartbeat3
                        Command                                                  status_initialization
                         Interface           command_code[43:0]
                                             command_busy                        status_observation
                                                                                                                   Status
                                                                                   status_correction             Interface
                                             icap_o[31:0]
                                                                                status_classification
                                             icap_clk                               status_injection
                                                                                 status_detect_only
                                             icap_csib
                           ICAP                                              status_diagnostic_scan
                        Interface 1          icap_rdwrb                        status_uncorrectable
                                                                                    status_essential
                                             icap_i[31:0]

                                             icap_prerror                        monitor_txdata[7:0]
                                                                                     monitor_txwrite
                                             icap_prdone                                                           Monitor
                                                                                        monitor_txfull           Interface 1
                                             icap_avail                          monitor_rxdata[7:0]
                                                                                     monitor_rxread
                     Master Clock            clk
                      Interface 2                                                   monitor_rxempty

                                             slr#_fecc_eccerrornotsingle4                     uart_tx                UART
                                                                                                                  Interface 2
                                             slr#_fecc_endofscan4                             uart_rx

                                             slr#_fecc_eccerrorsingle4
                     FRAME_ECC                                                      fetch_txdata[7:0]
                      Interface              slr#_fecc_crcerror4
                                                                                         fetch_txwrite
                                             slr#_fecc_endofframe4
                                                                                          fetch_txfull              Fetch
                                             slr#_fecc_far[26:0]4                                                Interface 1
                                                                                    fetch_rxdata[7:0]
                                             slr#_fecc_farsel[1:0]4
                                                                                         fetch_rxread

                                             cap_gnt                                    fetch_rxempty
                          ICAP
                       Arbitration           cap_rel                              fetch_tbladdr[31:0]
                        Interface
                                             cap_req
                                                                                                 spi_c
                                             aux_error_cr_ne                                    spi_d             Master SPI
                        Auxiliary                                                                                    Flash
                        Interface            aux_error_cr_es                                  spi_s_n             Interface 2

                                             aux_error_uc                                       spi_q


                 Legend:
                 1
                   Ports only available on the SEM controller.
                 2
                   Ports on the system-level example design solution.
                 3
                   There is a status_heartbeat port for each SLRs in a target device.
                 4
                   SSI implementation has a FRAME_ECC interface for each SLR.

                                                                                                                               X18677-121825




       The SSI implementation between UltraScale and UltraScale+ are unique. In UltraScale, the soft
       error mitigation function is executed separately in each SLR. There is one SEM controller per
       SLR, connected to the ICAP and FRAME_ECC in that SLR. In UltraScale+, the function is
       centralized to one controller. There is one SEM controller regardless of the number of SLRs
       in a device. The SEM controller is connected to one ICAP in the master SLR and a FRAME_ECC
       from each SLR. See Chapter 6: Example Design.

       The following tables provide a summary of the interface, dependencies on the IP feature, and the
       level of hierarchy where the interface is exposed. Figure 24: Example Design Block Diagram for
       Non-SSI Devices provides an example design block diagram that includes the IP hierarchy and
       its interface connections. For more information on the different hierarchy levels, see Structural
       Options.




PG187 (v3.1) July 22, 2026
                                                                                                                Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                                         39

## p.40

                                                                                        Chapter 3: Product Specification




       Table 14: Interfaces with Hierarchy Level

                                                                                      Hierarchy Level

                  Interfaces            Description                   Configuration                 Configuration
                                                                   Primitive Location =          Primitive Location =
                                                                     Example Design                      Core
        Command                  Interface to interact with      SEM controller                SEM controller
                                 SEM controller through
                                 minimal set of commands.
        ICAP                     Interface to ICAP to access     SEM controller. ICAP          Not exposed. ICAP Interface
                                 configuration memory            Interface connected to        connected to primitive within
                                 system.                         primitive in support level.   the core.
        System Clock             Interface to supply system      Support Wrapper level         Support Wrapper level
                                 clock to the solution.
        FRAME_ECC                Interface to FRAME_ECC to       SEM controller. FRAME_ECC     Not exposed. FRAME_ECC
                                 access information from         Interface connected to        Interface connected to
                                 the native configuration        primitive in support level.   primitive within the core.
                                 readback mechanism on the
                                 silicon.
                                 For UltraScale+ SSI devices,
                                 there is a FRAME_ECC
                                 interface for each SLR in the
                                 device.
        ICAP Arbitration         Interface to manage the         SEM controller                SEM controller
                                 sharing of ICAP with other
                                 blocks. Enables a simple way
                                 to manage graceful hand-off
                                 and resumption of the SEM
                                 controller use of the ICAP.
        Auxiliary                Interface provides              SEM controller                SEM controller
                                 mechanism to notify
                                 the controller of soft
                                 error events not directly
                                 observable to the controller.
        Status                   Interface provides updates      SEM controller                SEM controller
                                 on the state of the IP
                                 including its health.
                                 For UltraScale+ SSI devices,
                                 there is a separate
                                 status_heartbeat signal for
                                 each SLR in the device.
        Monitor                  Interface provides a          SEM controller                  SEM controller
                                 mechanism to interact
                                 with the controller that
                                 also provides comprehensive
                                 information about the
                                 controller behavior and
                                 current state. This interface
                                 is the preferred method for
                                 system interaction with the
                                 controller.
        UART                     Interface to the UART helper    Support level                 Support wrapper level
                                 block that serializes and de-
                                 serializes the byte-stream
                                 ASCII codes used by Monitor
                                 Interface. This interface is
                                 the preferred method for
                                 system interaction with the
                                 controller.




PG187 (v3.1) July 22, 2026
                                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                      40

## p.41

                                                                                        Chapter 3: Product Specification




       Table 14: Interfaces with Hierarchy Level (cont'd)

                                                                                       Hierarchy Level

                Interfaces                Description                 Configuration                 Configuration
                                                                   Primitive Location =          Primitive Location =
                                                                     Example Design                      Core
        Fetch                      Interface provides a         SEM controller                 SEM controller
                                   mechanism for the controller
                                   to request data from
                                   external source.
                                   •   Only available when
                                       error classification
                                       feature is enabled.
        SPI                        Interface to the SPI flash     Support level                Support wrapper level
                                   master helper block to
                                   retrieve essential bits data
                                   from an external SPI flash.
                                   •   Only available when
                                       error classification
                                       feature is enabled.


       The SEM controller has no reset input or output. It automatically initializes itself with an internal
       synchronous reset derived from the de-assertion of the global set reset (GSR) signal.

       The SEM controller is a fully synchronous design using icap_clk as the single clock. All state
       elements are synchronous to the rising edge of this clock. As a result, all interfaces are also
       synchronous to the rising edge of this clock.


       ICAP Interface
       The ICAP Interface is a point-to-point connection between the SEM controller and the ICAP
       primitive. The ICAP primitive enables read and write access to the registers inside the FPGA
       configuration system. The ICAP primitive and the behavior of the signals on this interface are
       described in the UltraScale Architecture Configuration User Guide (UG570). For Spartan UltraScale+
       FPGA, see the Spartan UltraScale+ FPGAs Configuration User Guide (UG860).

       This interface is exposed at the core level when the configuration primitives used by the IP (ICAP
       and FRAME_ECC) are located in the example design.

       Table 15: ICAP Interface Signals

                    Name                      Sense                       Direction                   Description
        icap_o[icap_width – 1:0]                High                              In           Receives O output of ICAP.
                                                                                               The variable icap_width is
                                                                                               equal to 32.
        icap_csib                               Low                           Out              Drives CSIB input of ICAP.
        icap_rdwrb                              Low                           Out              Drives RDWRB input of ICAP.
                                                                                               Read (Active-High) or Write
                                                                                               Active-Low) Select input.




PG187 (v3.1) July 22, 2026
                                                                                               Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                      41

## p.42

                                                                              Chapter 3: Product Specification




       Table 15: ICAP Interface Signals (cont'd)

                     Name                 Sense                   Direction                 Description
        icap_i[icap_width – 1:0]           High                      Out             Drives I input of ICAP. The
                                                                                     variable icap_width is equal
                                                                                     to 32.
        icap_clk                           Edge                       In             Receives the clock for the
                                                                                     design. This same clock
                                                                                     also must be applied to
                                                                                     the CLK input of ICAP. The
                                                                                     clock frequency must comply
                                                                                     with the ICAP input clock
                                                                                     requirements as specified in
                                                                                     the target device data sheet.
        icap_prdone                         Low                       In             Receives PRDONE output of
                                                                                     ICAP.
        icap_prerror                       High                       In             Receives PRERROR output of
                                                                                     ICAP.
        icap_avail                         High                       In             Receives AVAIL output of
                                                                                     ICAP.



       System Clock Interface
       The System Clock Interface is used to provide a system-level clock to the ICAP and SEM
       controller. Internally the clock signal is distributed on a global clock buffer to all the synchronous
       logic cell. This interface is available at the support wrapper level.

       For more information on this interface, see System Clock Interface.

       Table 16: Clock Interface Signals

                     Name                 Sense                   Direction                 Description
        clk                                High                       In             Clock input that drives the
                                                                                     ICAP and SEM controller.



       ICAP Arbitration Interface
       The ICAP Arbitration Interface simplifies the ability of your design to manage the SEM controller
       access to the ICAP or share the ICAP with other blocks and ensure safer hand-off of the ICAP
       controls. Ideally, this interface is used with a user-defined ICAP arbiter.

       For more information on this interface, see ICAP Arbitration Interface.




PG187 (v3.1) July 22, 2026
                                                                                     Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                             42

## p.43

                                                                                 Chapter 3: Product Specification




       Table 17: ICAP Arbitration Interface Signals

                  Name                Sense               Direction                           Description
        cap_gnt                        High                   In                For use with an ICAP arbiter. This signal
                                                                                is asserted by the arbiter to inform the
                                                                                SEM controller that it has permission
                                                                                to access the ICAP. After cap_gnt is
                                                                                asserted, it should remain asserted
                                                                                until cap_req is deasserted.
                                                                                If arbitration is not required, tie this
                                                                                signal to a constant 1.
        cap_rel                        High                   In                For use with an ICAP arbiter. This signal
                                                                                should be asserted by the arbiter on
                                                                                every clock cycle where something else
                                                                                is requesting access to the ICAP. When
                                                                                set to 1, the signal should remain at 1
                                                                                until cap_req returns to 0.
                                                                                This signal indicates to the IP that it
                                                                                should relinquish control of the ICAP at
                                                                                the earliest safe opportunity.
                                                                                If arbitration is not required, tie this
                                                                                signal to a constant 0.
        cap_req                        High                   Out               For use with an ICAP arbiter. This signal
                                                                                is asserted by the IP on every clock
                                                                                cycle where it has data to transfer to
                                                                                the ICAP.



       FRAME_ECC Interface
       The FRAME_ECC Interface is a point-to-point connection between the SEM controller and
       the FRAME_ECC primitive. The FRAME_ECC primitive provides a window into the soft error
       detection function in the FPGA configuration system. For UltraScale+ SSI devices, there are
       multiple FRAME_ECC Interfaces, one for each SLR in the device. The name of these FRAME_ECC
       Interface signals are pre-appended with "slr<#>_". The SLR number indicates which hardware SLR
       the FRAME_ECC primitive should be placed.

       Table 18: FRAME_ECC Interface Signals

                   Name                   Sense                     Direction                      Description
        fecc_eccerrornotsingle                High                     In                  Receives
                                                                                           ECCERRORNOTSINGLE
                                                                                           output of FRAME_ECC.
        fecc_eccerrorsingle                   High                     In                  Receive ECCERRORSINGLE
                                                                                           output of FRAME_ECC.
        fecc_endofframe                       High                     In                  Receive ENDOFFRRAME
                                                                                           output of FRAME_ECC.
        fecc_endofscan                        High                     In                  Receive ENDOFSCAN output
                                                                                           of FRAME_ECC.
        fecc_crcerror                         High                     In                  Receive CRCERROR output of
                                                                                           FRAME_ECC.
        fecc_farsel[1:0]                      High                     Out                 Send FARSEL input of
                                                                                           FRAME_ECC.




PG187 (v3.1) July 22, 2026
                                                                                           Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                     43

## p.44

                                                                                 Chapter 3: Product Specification




       Table 18: FRAME_ECC Interface Signals (cont'd)

                   Name                   Sense                     Direction                      Description
        fecc_far[far_width – 1:0]             High                     In                  Receives FAR output of
                                                                                           FRAME_ECC. When targeting
                                                                                           UltraScale devices, the
                                                                                           variable far_width is equal to
                                                                                           26. For all other architecture,
                                                                                           the variable far_width is
                                                                                           equal to 27.



       Status Interface
       The Status Interface provides a convenient set of decoded outputs that indicate, at a high level,
       what the controller is doing.

       For UltraScale+ SSI devices, there is a status_heartbeat signal for each SLR in the device.
       The name of these signals are pre-appended with "slr<#>_".

       For more information on this interface, see Status Interface.

       Table 19: Status Interface Signals

                  Name                Sense               Direction                          Description
        status_heartbeat               High                   Out               The heartbeat signal is active while
                                                                                status_observation, status_detect_only,
                                                                                or status_diagnostic_scan are asserted.
                                                                                This output issues a single cycle
                                                                                high pulse every time a single
                                                                                configuration frame is read. This signal
                                                                                can be used to implement an external
                                                                                watchdog timer to detect “controller
                                                                                stop” scenarios that can occur if
                                                                                the controller or clock distribution
                                                                                is disabled by soft errors. When
                                                                                status_observation, status_detect_only,
                                                                                and status_diagnostic_scan is
                                                                                deasserted, the behavior of the
                                                                                heartbeat signal is unspecified.
                                                                                For UltraScale+ SSI solution,
                                                                                status_heartbeat for all SLRs
                                                                                are only active when in
                                                                                status_observation, status_detect_only,
                                                                                or status_diagnostic_scan are asserted,
                                                                                identical to the behavior of a
                                                                                monolithic solution.
        status_initialization          High                   Out               The initialization signal is active during
                                                                                controller initialization, which occurs
                                                                                one time after the design begins
                                                                                operation.
        status_observation             High                   Out               The observation signal is active during
                                                                                controller observation of bit upsets.
                                                                                This signal remains active after an
                                                                                error detection while the controller
                                                                                queries the hardware for information.




PG187 (v3.1) July 22, 2026
                                                                                           Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                  44

## p.45

                                                                          Chapter 3: Product Specification




       Table 19: Status Interface Signals (cont'd)

                 Name                 Sense               Direction                   Description
        status_correction              High                   Out        The correction signal is active during
                                                                         controller correction of an error
                                                                         or during transition through this
                                                                         controller state if correction is disabled.
        status_classification          High                   Out        The classification signal is active during
                                                                         controller classification of an error
                                                                         or during transition through this
                                                                         controller state if error classification is
                                                                         disabled.
        status_injection               High                   Out        The injection signal is active during
                                                                         controller injection of an error. When
                                                                         an error injection is complete, and the
                                                                         controller is ready to inject another
                                                                         error or return to observation, this
                                                                         signal returns inactive.
        status_detect_only             High                   Out        The detect only signal is active when
                                                                         the controller is executing a detect only
                                                                         scan. When the scan is interrupted
                                                                         due to a detected error, the controller
                                                                         transitions to Idle state and this signal
                                                                         returns inactive.
        status_diagnostic_scan         High                   Out        The diagnostic scan signal is active
                                                                         when the controller is executing a
                                                                         diagnostic scan. When the single-pass
                                                                         diagnostic scan of the entire device
                                                                         configuration memory completes, the
                                                                         controller transitions to the Idle state
                                                                         and this signal returns inactive. This
                                                                         feature should only be used as a
                                                                         diagnostic tool and should not be used
                                                                         for real-time soft error mitigation.
        status_essential               High                   Out        The essential signal is an error
                                                                         classification status signal. Prior to
                                                                         exiting the Classification state, the
                                                                         controller sets this signal to reflect
                                                                         whether the error occurred on an
                                                                         essential bit(s). Then, the controller
                                                                         exits Classification state.
                                                                         This signal is sticky and is only updated
                                                                         when the controller encounters
                                                                         another error and classifies it.
        status_uncorrectable           High                   Out        The uncorrectable signal is an error
                                                                         correction status signal. Prior to exiting
                                                                         the Correction state, the controller sets
                                                                         this signal to reflect the correctability
                                                                         of the error. Then, the controller exits
                                                                         Correction state.


       The status_heartbeat output provides an indication that the controller is active. Although
       the controller mitigates soft errors, it can also be disrupted by soft errors. For example, the
       controller clock can be disabled by a soft error. If the status_heartbeat signal stops, you
       can take remedial action. In IDLE, all status_heartbeat stops and in Observation, Diagnostic
       Scan, and Detect only, all status_heartbeat toggles.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                            45

## p.46

                                                                                Chapter 3: Product Specification




       Command Interface
       The Command Interface provides a convenient set of inputs to command the controller to inject
       a bit error into configuration memory.

       For more information on this interface, see Command Interface.

       Table 20: Command Interface Signals

               Name                    Sense                 Direction                     Description
        command_strobe                  High                      In           The command control is used to
                                                                               indicate a command request. The
                                                                               command_strobe signal should be
                                                                               pulsed High for one cycle, synchronous
                                                                               to icap_clk, when command_busy is low
                                                                               concurrent with the application of a
                                                                               valid code to the command_code input.
        command_code[width –            High                      In           The command_code bus is used to
        1:0]                                                                   specify the command the controller
                                                                               should perform. The value on this
                                                                               bus is captured at the same time
                                                                               command_strobe is sampled active.
                                                                               The width of the command_code port is
                                                                               dependent on the target architecture.
                                                                               For UltraScale devices, the width is 40.
                                                                               For all other architecture, the width is
                                                                               44.
        command_busy                    High                     Out           The busy signal is used to
                                                                               indicate whether the controller is
                                                                               ready to process a command.
                                                                               Only assert command_strobe when
                                                                               command_busy is Low.


       The Command Interface provides a simple interface to perform error injection and software
       reset. For more information on how to use the interface and valid command codes, see
       Command Interface.

       Note: The Monitor Interface is the comprehensive and preferred interface for user interaction with the IP.
       See Monitor Interface.

       The use of this interface is entirely optional. If not used, all inputs can be tied to Low.


       Monitor Interface
       The Monitor Interface provides a mechanism for you to receive detailed status of the controller
       and to interact with it. The controller is designed to read commands and write status information
       to this interface as ASCII strings. The status and command capability of the Monitor Interface is a
       superset of the Status Interface and the Command Interface. This interface is always available at
       the core level. In the example design, this interface is connected to a UART helper block.




PG187 (v3.1) July 22, 2026
                                                                                         Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                               46

## p.47

                                                                             Chapter 3: Product Specification




       At the minimum, AMD recommends that you store the status sent on this interface into a FIFO
       as it assists in debugging any future behavior if and when it is needed. For more information, see
       Monitor Interface.

       Table 21: Monitor Interface Signals

                  Name                    Sense                  Direction                  Description
        monitor_txdata[7:0]                High                      Out            Parallel transmit data from
                                                                                    controller.
        monitor_txwrite                    High                      Out            Write strobe, qualifies
                                                                                    validity of parallel transmit
                                                                                    data.
        monitor_txfull                     High                      In             This signal implements flow
                                                                                    control on the transmit
                                                                                    channel, from the helper
                                                                                    block to the controller.
        monitor_rxdata[7:0]                High                      In             Parallel receive data from
                                                                                    the helper block.
        monitor_rxread                     High                      Out            Read strobe, acknowledges
                                                                                    receipt of parallel receive
                                                                                    data.
        monitor_rxempty                    High                      In             This signal implements flow
                                                                                    control on the receive
                                                                                    channel, from the helper
                                                                                    block to the controller.



       UART Interface
       As a convenience, the system-level example design provides a UART interface to ease integration
       of the Monitor Interface to a processor block by connecting the Monitor Interface to a UART
       helper block. You can use this UART interface to receive status information from the IP and send
       commands to inject errors to the IP and confirm that the error injected is detected and corrected.

       The UART helper block serializes status information generated by controllers (a byte stream
       of ASCII codes) for serial transmission. Similarly, the UART helper block de-serializes command
       information presented to controllers (a bitstream of ASCII codes) for parallel presentation to
       controllers.

       The UART helper block uses a standard serial communication protocol. The helper block contains
       synchronization and over sampling logic to support asynchronous serial devices that operate at
       the same nominal baud rate. For more information, see UART Interface.

       The resulting interface is directly compatible with a wide array of devices ranging from
       embedded microcontrollers to desktop computers. External level translators might be necessary
       depending on system requirements.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                              47

## p.48

                                                                               Chapter 3: Product Specification




       Table 22: UART Interface Signals

                   Name                    Sense                   Direction                  Description
        uart_tx                             Low                        Out            Serial transmit data.
        uart_rx                             Low                        In             Serial receive data.


       Note: This IP only supports CR+LF as a new line character. Please set UART Terminal Receive and Transmit
       options to CR+LF to receive / transmit correctly.


       Fetch Interface
       The Fetch Interface provides a mechanism for the controller to request data from an external
       source.

       During error classification, the controller might need a frame of essential bit data. The controller
       is designed to write a command describing the desired data to the Fetch Interface in binary. The
       external source must use the information to fetch the data and return it to the Fetch Interface.

       When error classification is enabled, this interface is always available at the core level. In the
       example design, this interface is connected to a SPI flash master helper block and a SPI Interface
       is used to connect this interface to an external SPI flash that contains the essential bits data.

       For more information on this interface, see Fetch Interface.

       Table 23: Fetch Interface Signals

                   Name                    Sense                   Direction                  Description
        fetch_txdata[7:0]                   High                       Out            Parallel transmit data from
                                                                                      controller.
        fetch_txwrite                       High                       Out            Write strobe, qualifies
                                                                                      validity of parallel transmit
                                                                                      data.
        fetch_txfull                        High                       In             This signal implements flow
                                                                                      control on the transmit
                                                                                      channel, from the helper
                                                                                      block to the controller.
        fetch_rxdata[7:0]                   High                       In             Parallel receive data from
                                                                                      the helper block.
        fetch_rxread                        High                       Out            Read strobe, acknowledges
                                                                                      receipt of parallel receive
                                                                                      data.
        fetch_rxempty                       High                       In             This signal implements flow
                                                                                      control on the receive
                                                                                      channel, from the helper
                                                                                      block to the controller.
        fetch_tbladdr[31:0]                 High                       In             Used to specify the starting
                                                                                      address of the controller
                                                                                      data table in the external
                                                                                      source.




PG187 (v3.1) July 22, 2026
                                                                                      Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                                48

## p.49

                                                                             Chapter 3: Product Specification




       SPI Interface
       As a convenience, the system-level example design provides a SPI Interface that connects to the
       Fetch Interface through a SPI flash master helper block to retrieve essential bits data from an
       external SPI flash. When present, the SPI flash master helper block in the system-level design
       example is a fixed-function SPI bus master.

       This helper block accepts commands from the controller through the Fetch Interface that
       consists of an address and a byte count. The helper block generates SPI bus transactions to
       fetch the requested data from an external SPI flash. The helper block formats the returned data
       for controllers to pick up.

       The helper block uses standard SPI bus protocol, implementing the most common mode (CPOL =
       0, CPHA = 0, often referred to as "Mode 0"). The SPI bus clock frequency is locked to one half of
       the system clock for the system-level design example. For more information, see SPI Interface.

       The resulting interface is directly compatible with a wide array of standard SPI flash. External
       level translators might be necessary depending on system requirements.

       Table 24: SPI Interface Signals

                  Name                    Sense                  Direction                 Description
        spi_c                              Edge                      Out            SPI bus clock for an external
                                                                                    SPI flash.
        spi_d                              High                      Out            SPI bus "master out, slave
                                                                                    in” signal for an external SPI
                                                                                    flash.
        spi_s_n                            Low                       Out            SPI bus select signal for an
                                                                                    external SPI flash.
        spi_q                              High                      In             SPI bus "master in, slave
                                                                                    out" signal for an external
                                                                                    SPI flash.



       Auxiliary Interface
       The Auxiliary Interface provides a mechanism to notify the controller of soft error events that
       take place in areas not directly observable to the controller through the monitoring of the
       configuration memory. For more information, see Auxiliary Interface.

       Table 25: Auxiliary Interface Signals

                  Name                    Sense                  Direction                 Description
        aux_error_cr_ne                    High                      In             Auxiliary input indicating
                                                                                    a correctable non-essential
                                                                                    error.
        aux_error_cr_es                    High                      In             Auxiliary input indicating a
                                                                                    correctable essential error.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                             49

## p.50

                                                                             Chapter 3: Product Specification




       Table 25: Auxiliary Interface Signals (cont'd)

                  Name                    Sense                  Direction                 Description
        aux_error_uc                       High                      In             Auxiliary input indicating
                                                                                    uncorrectable error.




PG187 (v3.1) July 22, 2026
                                                                                    Send Feedback
UltraScale Architecture Soft Error Mitigation Controller Product Guide                                           50
