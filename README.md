# FP8 E4M3 Floating-Point Arithmetic Unit (Verilog)

This repository contains the RTL design and verification of an FP8
floating-point adder/subtractor using the E4M3 format.

## Overview

- Format: FP8 E4M3 (1 sign, 4 exponent, 3 mantissa, bias = 7)
- Operations: Addition and Subtraction
- Architecture: Single-cycle, synchronous RTL
- Implementation: Bitwise logic only (no +, -, or \*)
- Target Use Case: DNN inference acceleration

## Features

- Normalized and denormalized number support
- Exponent alignment and significand normalization
- Overflow saturation and underflow flush-to-zero
- Status flags: zero, overflow, underflow
- Comprehensive verification (46 directed + random tests)

## Notes

- Rounding is implemented via truncation
- NaN/Infinity handling is outside the project scope
- Designed as part of an academic project

## Tools

- Language: Verilog HDL
- Simulation: ModelSim
