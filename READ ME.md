# AMBA APB-Based System-on-Chip

## Project Overview

I designed an AMBA APB-based System-on-Chip using Verilog HDL. The project integrates multiple memory-mapped peripherals through a shared APB interconnect.

The system includes GPIO, Timer, UART, SPI and an Interrupt Controller. Each peripheral has its own address range and communicates through the APB protocol.

The design focuses on peripheral integration, bus communication, register-level control and functional verification.

## Architecture

The system consists of:

- APB Address Decoder
- APB Interconnect
- GPIO Controller
- Programmable Timer
- UART Communication Interface
- SPI Master Controller
- Interrupt Controller
- Top-Level SoC Module

## Memory Map

| Peripheral | Address Range |
|---|---|
| GPIO | 0x0000–0x0FFF |
| Timer | 0x1000–0x1FFF |
| UART | 0x2000–0x2FFF |
| SPI | 0x3000–0x3FFF |
| Interrupt Controller | 0x4000–0x4FFF |

## Features

- APB setup and access phase implementation.
- Address-based peripheral selection.
- Memory-mapped peripheral registers.
- GPIO input and output control.
- Programmable timer with interrupt generation.
- UART 8-bit serial communication.
- SPI Master Mode 0 communication.
- Interrupt enable, pending and clear registers.
- Invalid-address error handling.
- Top-level system integration.

## Tools Used

- Verilog HDL
- Icarus Verilog
- GTKWave
- Xilinx Vivado

## Simulation

The design uses Verilog testbenches to verify individual modules and the complete SoC.

Simulation targets include:

- Peripheral register read/write operations.
- APB address decoding.
- Peripheral selection and response multiplexing.
- Timer operation and interrupt generation.
- SPI data transmission and reception.
- Interrupt controller operation.
- Invalid-address handling.

Add actual simulation results and waveform screenshots after running the testbenches.

## Project Structure

```text
APB-SoC/
├── rtl/
├── testbench/
├── simulation/
├── documentation/
├── screenshots/
└── README.md
```

## Future Improvements

- Integrate an RV32I RISC-V processor as the APB master.
- Implement DMA support.
- Add a more robust UART receiver and verification.
- Perform FPGA implementation and hardware testing.
- Analyse synthesis area and timing reports.

## Learning Outcomes

Through this project, I worked on APB bus communication, memory-mapped register design, peripheral integration, interrupt handling, Verilog RTL development and simulation-based verification.
## AUTHOR 
SHAIK THANEDAR MUJEEB 