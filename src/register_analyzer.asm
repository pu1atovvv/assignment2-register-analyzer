; ======================================================================
; register_analyzer.asm
; Assignment 2: registers, addressing modes, processor flags, bitwise ops
; Environment: SASM, NASM, x64 mode, Windows
;
; Lines marked [BP n] are good places for a SASM breakpoint. The debugger
; stops BEFORE the marked line runs, so the previous result is visible.
; ======================================================================

%include "io64.inc"

default rel                         ; address labels relative to RIP

; Print a text label and a hexadecimal value: SHOW_HEX "text", size, variable
%macro SHOW_HEX 3
    PRINT_STRING %1
    PRINT_HEX %2, [%3]
    NEWLINE
%endmacro

; Print four flag bytes (ZF, CF, SF, OF): SHOW_FLAGS "text", variable
%macro SHOW_FLAGS 2
    PRINT_STRING %1
    PRINT_STRING " ZF="
    PRINT_UDEC 1, [%2]
    PRINT_STRING " CF="
    PRINT_UDEC 1, [%2 + 1]
    PRINT_STRING " SF="
    PRINT_UDEC 1, [%2 + 2]
    PRINT_STRING " OF="
    PRINT_UDEC 1, [%2 + 3]
    NEWLINE
%endmacro

section .data
    ; Part 1: register operations
    value_a     dq 100
    value_b     dq 250
    value_c     dq 500
    byte_data   db 0x3A
    word_data   dw 0x1234

    ; Part 2: addressing modes
    numbers     dq 10, 20, 30, 40, 50

    ; Part 4: bitwise operations
    bit_a       db 0x3C             ; 0011 1100b
    bit_b       db 0x0F             ; 0000 1111b

section .bss
    ; Part 1: RAX after each step of the experiment
    rax_initial     resq 1
    rax_after_al    resq 1
    rax_after_ax    resq 1
    rax_after_eax   resq 1

    ; Part 2: values read from the array
    direct_value    resq 1          ; numbers[0], direct
    indirect_value  resq 1          ; numbers[0], register indirect
    indexed_value   resq 1          ; numbers[2], base + index*scale
    fourth_value    resq 1          ; numbers[3], base + index*scale
    second_value    resq 1          ; numbers[1], base + displacement
    third_value     resq 1          ; numbers[2], base + index*scale + displacement
    fifth_value     resq 1          ; numbers[4], base + index*scale + displacement

    ; Part 3: results and flags
    zero_result     resq 1
    borrow_result   resw 1
    overflow_result resb 1
    zero_flags      resb 4          ; order of bytes: ZF, CF, SF, OF
    borrow_flags    resb 4
    overflow_flags  resb 4

    ; Part 4: results and flags
    and_result      resb 1
    or_result       resb 1
    xor_result      resb 1
    not_result      resb 1
    xor_flags       resb 4          ; flags right before NOT
    not_flags       resb 4          ; flags right after NOT

section .text
global main

main:
    mov     rbp, rsp                ; for correct debugging
    push    rbx                     ; RBX must be preserved for the caller

; ----------------------------------------------------------------------
; PART 1. REGISTER OPERATIONS
; ----------------------------------------------------------------------
register_assignment:
    mov     rax, [value_a]          ; RAX = 100 (0x64)
    mov     rbx, [value_b]          ; RBX = 250 (0xFA)
    mov     rcx, [value_c]          ; RCX = 500 (0x1F4)
    xor     edx, edx                ; clear RDX so only DX holds data
    mov     al, [byte_data]         ; [BP 1] AL = 0x3A, replaces 0x64 in RAX
    mov     dx, [word_data]         ; DX = 0x1234, so DH = 0x12, DL = 0x34

rax_experiment:
    mov     rax, 0x123456789ABCDEF0 ; [BP 2]
    mov     [rax_initial], rax      ; [BP 3] EAX=9ABCDEF0 AX=DEF0 AH=DE AL=F0
    mov     al, 0x55                ; changes bits 0-7 only
    mov     [rax_after_al], rax     ; [BP 4] RAX = 0x123456789ABCDE55
    mov     ax, 0x1122              ; changes bits 0-15 only
    mov     [rax_after_ax], rax     ; [BP 5] RAX = 0x123456789ABC1122
    mov     eax, 0xAABBCCDD         ; writes bits 0-31 and clears bits 32-63
    mov     [rax_after_eax], rax    ; [BP 6] RAX = 0x00000000AABBCCDD

; The same rules hold for RBX, RCX and RDX.
other_registers:
    mov     rbx, 0x1111222233334444
    mov     bl, 0x55                ; RBX = 0x1111222233334455
    mov     bh, 0x66                ; RBX = 0x1111222233336655
    mov     rcx, 0x1111222233334444 ; [BP 7]
    mov     cx, 0x7788              ; RCX = 0x1111222233337788 (CH=77 CL=88)
    mov     rdx, 0x1111222233334444
    mov     edx, 0x99AABBCC         ; RDX = 0x0000000099AABBCC (DH=BB DL=CC)

; ----------------------------------------------------------------------
; PART 2. ADDRESSING MODES
; ----------------------------------------------------------------------
register_and_immediate:
    mov     rax, rbx                ; [BP 8] register: destination RAX, source RBX
    mov     rcx, 100                ; immediate: the constant is in the instruction
    mov     rdx, 0x1234             ; immediate: hexadecimal constant

direct_addressing:
    mov     rax, [numbers]          ; [BP 9] RAX = numbers[0] = 10
    mov     [direct_value], rax

indirect_addressing:
    lea     rbx, [numbers]          ; RBX = address of the array, not its data
    mov     rax, [rbx]              ; RAX = numbers[0] = 10
    mov     [indirect_value], rax

based_indexed_addressing:           ; address = RBX + RCX*8
    mov     rcx, 2
    mov     rax, [rbx + rcx*8]      ; RAX = numbers[2] = 30
    mov     [indexed_value], rax
    inc     rcx                     ; move to the next element
    mov     rax, [rbx + rcx*8]      ; RAX = numbers[3] = 40
    mov     [fourth_value], rax

displacement_addressing:            ; address = RBX + RCX*8 + displacement
    mov     rax, [rbx + 8]          ; RAX = numbers[1] = 20
    mov     [second_value], rax
    mov     rcx, 1
    mov     rax, [rbx + rcx*8 + 8]  ; 1*8 + 8 = 16, RAX = numbers[2] = 30
    mov     [third_value], rax
    mov     rax, [rbx + rcx*8 + 24] ; 1*8 + 24 = 32, RAX = numbers[4] = 50
    mov     [fifth_value], rax

; ----------------------------------------------------------------------
; PART 3. PROCESSOR FLAGS
; MOV and SETcc do not change flags, so the result is stored first and
; then ZF, CF, SF and OF are saved as four bytes (0 or 1).
; ----------------------------------------------------------------------
zero_flag_test:
    mov     rax, 25                 ; [BP 10]
    sub     rax, 25                 ; 25 - 25 = 0
    mov     [zero_result], rax      ; [BP 11] ZF=1 CF=0 SF=0 OF=0
    setz    [zero_flags]
    setc    [zero_flags + 1]
    sets    [zero_flags + 2]
    seto    [zero_flags + 3]

carry_and_sign_flag_test:
    mov     ax, 3
    sub     ax, 5                   ; 3 - 5 needs a borrow, AX = 0xFFFE
    mov     [borrow_result], ax     ; [BP 12] ZF=0 CF=1 SF=1 OF=0
    setz    [borrow_flags]
    setc    [borrow_flags + 1]
    sets    [borrow_flags + 2]
    seto    [borrow_flags + 3]

overflow_flag_test:
    mov     al, 127                 ; largest signed 8-bit value
    add     al, 1                   ; AL = 0x80, which is -128 when signed
    mov     [overflow_result], al   ; [BP 13] ZF=0 CF=0 SF=1 OF=1
    setz    [overflow_flags]
    setc    [overflow_flags + 1]
    sets    [overflow_flags + 2]
    seto    [overflow_flags + 3]

; ----------------------------------------------------------------------
; PART 4. BITWISE OPERATIONS
; ----------------------------------------------------------------------
and_operation:
    mov     al, [bit_a]
    and     al, [bit_b]             ; 0011 1100 AND 0000 1111 = 0000 1100
    mov     [and_result], al        ; [BP 14] AL = 0x0C

or_operation:
    mov     al, [bit_a]
    or      al, [bit_b]             ; 0011 1100 OR 0000 1111 = 0011 1111
    mov     [or_result], al         ; [BP 15] AL = 0x3F

xor_operation:
    mov     al, [bit_a]
    xor     al, [bit_b]             ; 0011 1100 XOR 0000 1111 = 0011 0011
    mov     [xor_result], al        ; [BP 16] AL = 0x33
    setz    [xor_flags]
    setc    [xor_flags + 1]
    sets    [xor_flags + 2]
    seto    [xor_flags + 3]

not_operation:
    mov     al, [bit_a]
    not     al                      ; NOT 0011 1100 = 1100 0011
    mov     [not_result], al        ; [BP 17] AL = 0xC3, flags same as after XOR
    setz    [not_flags]
    setc    [not_flags + 1]
    sets    [not_flags + 2]
    seto    [not_flags + 3]

; ----------------------------------------------------------------------
; OUTPUT. Print the values that the program stored in memory.
; ----------------------------------------------------------------------
print_results:
    PRINT_STRING "Registers (hex)"  ; [BP 18] all results are in memory here
    NEWLINE
    SHOW_HEX "RAX initial:       ", 8, rax_initial
    SHOW_HEX "RAX after AL:      ", 8, rax_after_al
    SHOW_HEX "RAX after AX:      ", 8, rax_after_ax
    SHOW_HEX "RAX after EAX:     ", 8, rax_after_eax

    NEWLINE
    PRINT_STRING "Array elements (decimal)"
    NEWLINE
    PRINT_STRING "direct [0]:        "
    PRINT_DEC 8, [direct_value]
    NEWLINE
    PRINT_STRING "indirect [0]:      "
    PRINT_DEC 8, [indirect_value]
    NEWLINE
    PRINT_STRING "indexed [2], [3]:  "
    PRINT_DEC 8, [indexed_value]
    PRINT_STRING ", "
    PRINT_DEC 8, [fourth_value]
    NEWLINE
    PRINT_STRING "displ [1],[2],[4]: "
    PRINT_DEC 8, [second_value]
    PRINT_STRING ", "
    PRINT_DEC 8, [third_value]
    PRINT_STRING ", "
    PRINT_DEC 8, [fifth_value]
    NEWLINE

    NEWLINE
    PRINT_STRING "Flags"
    NEWLINE
    SHOW_HEX "25 - 25 = 0x", 8, zero_result
    SHOW_FLAGS "   ", zero_flags
    SHOW_HEX "3 - 5 = 0x", 2, borrow_result
    SHOW_FLAGS "   ", borrow_flags
    SHOW_HEX "127 + 1 = 0x", 1, overflow_result
    SHOW_FLAGS "   ", overflow_flags

    NEWLINE
    PRINT_STRING "Bitwise (hex)"
    NEWLINE
    SHOW_HEX "AND: ", 1, and_result
    SHOW_HEX "OR:  ", 1, or_result
    SHOW_HEX "XOR: ", 1, xor_result
    SHOW_HEX "NOT: ", 1, not_result
    SHOW_FLAGS "before NOT:", xor_flags
    SHOW_FLAGS "after NOT: ", not_flags

    pop     rbx                     ; restore the caller's RBX
    xor     eax, eax                ; return code 0
    ret
