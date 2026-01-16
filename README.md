# Hamming Decoder (x86 Assembly)

A simple **Hamming (21,16) decoder** implemented in x86 Assembly.  
This program demonstrates **error detection and correction** at the bit level using low-level Assembly programming and DOS interrupts.

---

## Overview

This project allows you to input **21 bits** of data, automatically detects and corrects a **single-bit error**, and outputs the original **16 data bits**.  
It serves as a demonstration of **low-level programming, bitwise operations, and error correction logic** in a compact Assembly program.

---

## Features

- Detects and corrects **single-bit errors** in a 21-bit input.
- Identifies if multiple errors occur and informs the user.
- Extracts and displays the **original 16 data bits**, ignoring parity bits.
- Fully contained in a **single `.asm` file**.
- Educational example suitable for learning **Assembly programming** and **Hamming codes**.

---

## Example Usage

### Example 1 – No errors

Input:  
110001111111001111111
Output:  
No error.
Extracted 16 data bits are: 0011111100111111


### Example 2 – Single-bit error

Input:  
100001111111001111111
Output:  
Single-bit error at index: 2
Extracted 16 data bits are: 0011111100111111
