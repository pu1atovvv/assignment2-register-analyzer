# Assignment 2: Register and Memory Operations Analyzer

## A. Project Overview

This project is a NASM x86-64 program for SASM. It shows how registers of different sizes are connected, how an instruction finds its data in memory, how arithmetic changes the processor flags, and how bitwise instructions work.

The program:

- loads variables of different sizes into registers and changes parts of RAX, RBX, RCX and RDX;
- reads an array with direct, register indirect, based-indexed and displacement addressing;
- runs three arithmetic operations that set ZF, CF, SF and OF;
- runs AND, OR, XOR and NOT on 8-bit values;
- stores the results in memory and prints them at the end.

Source file: `src/register_analyzer.asm`. Comments `[BP 1]` to `[BP 18]` mark the lines where the registers and flags are worth checking. The screenshots show the same code without comments, so the line numbers in them are different.

## B. Register Organization

### General-purpose registers

RAX, RBX, RCX, RDX, RSI, RDI and R8–R15 hold numbers and addresses for normal calculations. RSP and RBP belong to the same group in the hardware, but they normally manage the stack.

A smaller register is not a separate storage place. It is a part of the larger one:

| 64 bits | Low 32 bits | Low 16 bits | Bits 8–15 | Bits 0–7 |
|---|---|---|---|---|
| RAX | EAX | AX | AH | AL |
| RBX | EBX | BX | BH | BL |
| RCX | ECX | CX | CH | CL |
| RDX | EDX | DX | DH | DL |

### Register assignment

| Instruction | Result |
|---|---|
| `mov rax, [value_a]` | RAX = 100 (0x64) |
| `mov rbx, [value_b]` | RBX = 250 (0xFA) |
| `mov rcx, [value_c]` | RCX = 500 (0x1F4) |
| `mov al, [byte_data]` | AL = 0x3A, so RAX changes from 0x64 to 0x3A |
| `mov dx, [word_data]` | DX = 0x1234, DH = 0x12, DL = 0x34 |

![Register assignment](docs/screenshots/01_register_assignment.png)

### RAX experiment

| Step | RAX after the step | What changed |
|---|---|---|
| `mov rax, 0x123456789ABCDEF0` | `0x123456789ABCDEF0` | everything |
| `mov al, 0x55` | `0x123456789ABCDE55` | only the lowest byte |
| `mov ax, 0x1122` | `0x123456789ABC1122` | only the lowest two bytes |
| `mov eax, 0xAABBCCDD` | `0x00000000AABBCCDD` | the low half is written, the high half becomes 0 |

After the first step EAX = `0x9ABCDEF0`, AX = `0xDEF0`, AH = `0xDE` and AL = `0xF0`.

![RAX initial value](docs/screenshots/02_rax_initial.png)
![RAX after AL](docs/screenshots/03_rax_after_al.png)
![RAX after AX](docs/screenshots/04_rax_after_ax.png)
![RAX after EAX](docs/screenshots/05_rax_after_eax.png)

**Why does writing EAX clear the upper half of RAX?** It is a rule of the x86-64 architecture: every 32-bit register result is zero-extended to 64 bits. Because of this, the new value does not depend on the old upper half, so the processor does not have to wait for the old value and merge it. Writes to 8-bit and 16-bit registers keep the older behaviour and leave the other bits unchanged.

The other registers follow the same rules:

| Instructions | Result |
|---|---|
| RBX = `0x1111222233334444`, then BL = `0x55`, BH = `0x66` | `0x1111222233336655` |
| RCX = `0x1111222233334444`, then CX = `0x7788` | `0x1111222233337788` |
| RDX = `0x1111222233334444`, then EDX = `0x99AABBCC` | `0x0000000099AABBCC` |

![RBX, RCX and RDX](docs/screenshots/06_other_registers.png)

### Special-purpose registers

| Register | Role |
|---|---|
| RIP | Holds the address of the next instruction. It is changed by normal execution, jumps, calls and returns, not by `mov`. |
| RFLAGS | Holds status bits such as ZF, CF, SF and OF, and some control bits. |
| RSP | Points to the top of the stack. `push` and `call` decrease it by 8, `pop` and `ret` increase it by 8. |
| RBP | Usually marks a fixed point in the stack frame of a function. |
| CS | Selects the code segment and helps define the mode and privilege level of the running code. |
| DS | Data segment. Its base is treated as 0 in 64-bit mode. |
| SS | Stack segment. Its base is also treated as 0 in 64-bit mode. |
| ES | Extra segment, used by old string instructions. Its base is treated as 0 in 64-bit mode. |

RAX, RBX, RCX and RDX are used here for calculations. RIP, RFLAGS and the segment registers have special purposes only. RSP and RBP can technically take part in arithmetic, but they are reserved for the stack. The program does not modify any segment register.

**How RIP changes.** After each instruction RIP grows by the length of that instruction, and x86-64 instructions have different lengths. An example from the debugger:

| RIP | Instruction | Length |
|---|---|---|
| `0x401508` | `mov rax, 0x123456789ABCDEF0` | 10 bytes |
| `0x401512` | `mov [rax_initial], rax` | 7 bytes |
| `0x401519` | `mov al, 0x55` | 2 bytes |
| `0x40151B` | next instruction | |

A jump, call or return puts a completely new address into RIP. RSP was `0x61FE68` at the start of `main` and `0x61FE60` after `push rbx`, which is a difference of 8 bytes. Exact addresses can be different on another computer or in another build.

RIP, RSP and RFLAGS (called `eflags` in SASM) are visible in the register panel of every debugger screenshot. The first three screenshots above show RIP at `0x401508`, `0x401512` and `0x40151B`.

## C. Addressing Modes

### Register and immediate operands

| Instruction | Destination | Source | Mode |
|---|---|---|---|
| `mov rax, rbx` | RAX | RBX | register |
| `mov rcx, 100` | RCX | constant 100 | immediate |
| `mov rdx, 0x1234` | RDX | constant 0x1234 | immediate |

With a register operand, the value is taken from a register and can be different each time. With an immediate operand, the value is a constant written inside the instruction itself. Neither of these sources needs a read from data memory.

### Memory operands

The general formula is:

```text
effective address = base + index * scale + displacement
```

- **Base**: a register with the starting address, here RBX = address of `numbers`.
- **Index**: a register with the element number, here RCX.
- **Scale**: 1, 2, 4 or 8. Here it is 8, because one `dq` element takes 8 bytes.
- **Displacement**: a constant number of bytes added to the address.

| Mode | Operand | Offset from `numbers` | Value | Stored in |
|---|---|---|---|---|
| Direct | `[numbers]` | 0 | 10 | `direct_value` |
| Register indirect | `[rbx]` | 0 | 10 | `indirect_value` |
| Based-indexed, RCX = 2 | `[rbx + rcx*8]` | 2*8 = 16 | 30 | `indexed_value` |
| Based-indexed, RCX = 3 | `[rbx + rcx*8]` | 3*8 = 24 | 40 | `fourth_value` |
| Base + displacement | `[rbx + 8]` | 8 | 20 | `second_value` |
| Base + index + displacement, RCX = 1 | `[rbx + rcx*8 + 8]` | 8 + 8 = 16 | 30 | `third_value` |
| Base + index + displacement, RCX = 1 | `[rbx + rcx*8 + 24]` | 8 + 24 = 32 | 50 | `fifth_value` |

For example, in the debugger RBX was `0x40702B`. The address of `numbers[2]` is `0x40702B + 2*8 = 0x40703B`, and the value there is 30.

`lea rbx, [numbers]` only calculates the address and puts it in RBX. `mov rax, [numbers]` reads the data at that address. The line `default rel` makes NASM encode variable addresses relative to RIP, which is the usual way in 64-bit code.

![Array and the values read from it](docs/screenshots/07_array_memory.png)

## D. Processor Flags

- **ZF** is 1 when the result is zero.
- **CF** is 1 when an unsigned operation has a carry or a borrow.
- **SF** is a copy of the most significant bit of the result.
- **OF** is 1 when a signed result does not fit in the operand size.

| Operation | Result | ZF | CF | SF | OF | RFLAGS |
|---|---|---|---|---|---|---|
| 25 - 25 (64-bit) | 0 | 1 | 0 | 0 | 0 | `0x246` |
| 3 - 5 (16-bit) | 0xFFFE | 0 | 1 | 1 | 0 | `0x293` |
| 127 + 1 (8-bit) | 0x80 | 0 | 0 | 1 | 1 | `0xA92` |

The second operation covers two experiments, CF and SF. RFLAGS also contains other bits (for example PF, AF and IF), so its full value is not made only from these four flags.

**25 - 25.** All bits of the result are 0, so ZF = 1. There is no borrow, the top bit is 0, and the signed result is correct, so the other three flags are 0.

![Flags after 25 - 25](docs/screenshots/08_flags_zero.png)

**3 - 5.** As unsigned numbers, 3 is smaller than 5, so the subtraction has to borrow from outside the 16 bits. The result is 65536 + 3 - 5 = 65534 = 0xFFFE and CF = 1. The top bit (bit 15) of 0xFFFE is 1, so SF = 1. As a signed number 0xFFFE is -2, which is the right answer, so OF = 0.

![Flags after 3 - 5](docs/screenshots/09_flags_carry_sign.png)

**127 + 1.** A signed byte can hold values from -128 to 127. The real answer, 128, does not fit, and the bits 1000 0000 mean -128. Two positive numbers gave a negative result, so OF = 1. The top bit is 1, so SF = 1.

![Flags after 127 + 1](docs/screenshots/10_flags_overflow.png)

**Signed overflow and unsigned carry.** The processor does one addition or subtraction and reports both views of it. CF tells whether the result is wrong for unsigned numbers, and OF tells whether it is wrong for signed numbers. They are independent: 127 + 1 = 128 fits in an unsigned byte (CF = 0) but not in a signed byte (OF = 1), while 3 - 5 is the opposite case (CF = 1, OF = 0).

The flag combinations are different because each flag checks a different property of the result. The program saves the flags with `setz`, `setc`, `sets` and `seto`. These instructions and `mov` do not change the flags.

## E. Bitwise Operations

| Operation | Operand A | Operand B | Result | A in binary | B in binary | Result in binary |
|---|---|---|---|---|---|---|
| AND | 0x3C | 0x0F | 0x0C | 0011 1100 | 0000 1111 | 0000 1100 |
| OR | 0x3C | 0x0F | 0x3F | 0011 1100 | 0000 1111 | 0011 1111 |
| XOR | 0x3C | 0x0F | 0x33 | 0011 1100 | 0000 1111 | 0011 0011 |
| NOT | 0x3C | — | 0xC3 | 0011 1100 | — | 1100 0011 |

Bits are numbered from 0 on the right.

- **AND** gives 1 only when both bits are 1. Bits 2 and 3 remain set. It is useful for keeping some bits and clearing the others.
- **OR** gives 1 when at least one bit is 1. Bits 0–5 are set. It is useful for turning bits on.
- **XOR** gives 1 when the two bits are different. The operands differ in bits 0, 1, 4 and 5. It is useful for switching bits.
- **NOT** has one operand and changes every 0 to 1 and every 1 to 0. Bits 0, 1, 6 and 7 are set in the result.

AND, OR and XOR set ZF and SF from the result and always clear CF and OF. **NOT does not modify any flags**: the instruction is defined this way in the x86 architecture, as a plain inversion of bits and not an arithmetic or comparison operation. The program shows it: after `not al` the result 0xC3 has its top bit set, but SF is still 0, as it was after XOR. RFLAGS is `0x206` both before and after NOT.

![AND result](docs/screenshots/11_and.png)
![OR result](docs/screenshots/12_or.png)
![XOR result](docs/screenshots/13_xor.png)
![NOT result](docs/screenshots/14_not.png)

## F. Instructions to Compile and Run

**Environment:** 64-bit Windows and SASM 3 with its built-in NASM, GCC and GDB. The program uses `io64.inc`, which comes with SASM.

1. Open SASM and go to **Settings → Settings → Build**. Choose **NASM** and **x64** mode.
2. Choose **File → Open** and select `src/register_analyzer.asm`.
3. Press **Build**, then **Run**. The results appear in the output field.
4. To debug, press **Debug** (F5) and move through the program with **Step over** (F10) to the `[BP n]` lines. Turn on **Show registers** and **Show memory** in the Debug menu. The screenshots were taken this way, because continuing from one breakpoint to the next did not work reliably in SASM 3 on the test computer.
5. The highlighted line has not been executed yet, so the result of the previous instruction is visible.

Expected output:

```text
Registers (hex)
RAX initial:       123456789abcdef0
RAX after AL:      123456789abcde55
RAX after AX:      123456789abc1122
RAX after EAX:     aabbccdd

Array elements (decimal)
direct [0]:        10
indirect [0]:      10
indexed [2], [3]:  30, 40
displ [1],[2],[4]: 20, 30, 50

Flags
25 - 25 = 0x0
    ZF=1 CF=0 SF=0 OF=0
3 - 5 = 0xfffe
    ZF=0 CF=1 SF=1 OF=0
127 + 1 = 0x80
    ZF=0 CF=0 SF=1 OF=1

Bitwise (hex)
AND: c
OR:  3f
XOR: 33
NOT: c3
before NOT: ZF=0 CF=0 SF=0 OF=0
after NOT:  ZF=0 CF=0 SF=0 OF=0
```

![Program output, first part](docs/screenshots/15_program_output.png)
![Program output, last part](docs/screenshots/16_program_output_end.png)

## G. Reflection

The register experiments show that AL, AX and EAX are parts of RAX, and that the size of a write matters: 8-bit and 16-bit writes keep the rest of the register, but a 32-bit write clears the upper half. Addressing modes give several ways to reach the same data. A label is enough for one variable, while a base and a scaled index are better for arrays, because only the index has to change.

Flags are important because conditional jumps use them to make decisions, and the same result can be correct for unsigned numbers and wrong for signed ones. Bitwise operations are used in practice for masks, permissions, device registers and network addresses. Two places in this program need care: loading AL after RAX changes the value already in RAX, and the flags must be checked before another arithmetic or logical instruction replaces them.
