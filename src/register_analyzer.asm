; ======================================================================
; register_analyzer.asm
; Assignment 2: registers, addressing modes, processor flags, bitwise ops
; Environment: SASM, NASM, x64 mode, Windows
;
; Lines marked [BP n] are good places for a SASM breakpoint. The debugger
; stops BEFORE the marked line runs, so the previous result is visible.
; ======================================================================

%include "io64.inc"

default rel                        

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
    direct_value    resq 1          
    indirect_value  resq 1          
    indexed_value   resq 1          
    fourth_value    resq 1          
    second_value    resq 1          
    third_value     resq 1          
    fifth_value     resq 1          

    ; Part 3: results and flags
    zero_result     resq 1
    borrow_result   resw 1
    overflow_result resb 1
    zero_flags      resb 4         
    borrow_flags    resb 4
    overflow_flags  resb 4

    ; Part 4: results and flags
    and_result      resb 1
    or_result       resb 1
    xor_result      resb 1
    not_result      resb 1
    xor_flags       resb 4          
    not_flags       resb 4          

section .text
global main

main:
    mov     rbp, rsp               
    push    rbx                    


; PART 1. REGISTER OPERATIONS

register_assignment:
    mov     rax, [value_a]          
    mov     rbx, [value_b]          
    mov     rcx, [value_c]         
    xor     edx, edx                
    mov     al, [byte_data]         
    mov     dx, [word_data]         

rax_experiment:
    mov     rax, 0x123456789ABCDEF0 
    mov     [rax_initial], rax      
    mov     al, 0x55               
    mov     [rax_after_al], rax     
    mov     ax, 0x1122              
    mov     [rax_after_ax], rax     
    mov     eax, 0xAABBCCDD       
    mov     [rax_after_eax], rax    

; The same rules hold for RBX, RCX and RDX.
other_registers:
    mov     rbx, 0x1111222233334444
    mov     bl, 0x55               
    mov     bh, 0x66                
    mov     rcx, 0x1111222233334444 
    mov     cx, 0x7788              
    mov     rdx, 0x1111222233334444
    mov     edx, 0x99AABBCC         


; PART 2. ADDRESSING MODES

register_and_immediate:
    mov     rax, rbx              
    mov     rcx, 100               
    mov     rdx, 0x1234             

direct_addressing:
    mov     rax, [numbers]         
    mov     [direct_value], rax

indirect_addressing:
    lea     rbx, [numbers]        
    mov     rax, [rbx]             
    mov     [indirect_value], rax

based_indexed_addressing:           
    mov     rcx, 2
    mov     rax, [rbx + rcx*8]      
    mov     [indexed_value], rax
    inc     rcx                   
    mov     rax, [rbx + rcx*8]      
    mov     [fourth_value], rax

displacement_addressing:           
    mov     rax, [rbx + 8]
    mov     [second_value], rax
    mov     rcx, 1
    mov     rax, [rbx + rcx*8 + 8]  
    mov     [third_value], rax
    mov     rax, [rbx + rcx*8 + 24] 
    mov     [fifth_value], rax


; PART 3. PROCESSOR FLAGS



zero_flag_test:
    mov     rax, 25                
    sub     rax, 25               
    mov     [zero_result], rax     
    setz    [zero_flags]
    setc    [zero_flags + 1]
    sets    [zero_flags + 2]
    seto    [zero_flags + 3]

carry_and_sign_flag_test:
    mov     ax, 3
    sub     ax, 5                 
    mov     [borrow_result], ax   
    setz    [borrow_flags]
    setc    [borrow_flags + 1]
    sets    [borrow_flags + 2]
    seto    [borrow_flags + 3]

overflow_flag_test:
    mov     al, 127                 
    add     al, 1                   
    mov     [overflow_result], al   
    setz    [overflow_flags]
    setc    [overflow_flags + 1]
    sets    [overflow_flags + 2]
    seto    [overflow_flags + 3]


; PART 4. BITWISE OPERATIONS

and_operation:
    mov     al, [bit_a]
    and     al, [bit_b]            
    mov     [and_result], al       

or_operation:
    mov     al, [bit_a]
    or      al, [bit_b]           
    mov     [or_result], al        

xor_operation:
    mov     al, [bit_a]
    xor     al, [bit_b]           
    mov     [xor_result], al        
    setz    [xor_flags]
    setc    [xor_flags + 1]
    sets    [xor_flags + 2]
    seto    [xor_flags + 3]

not_operation:
    mov     al, [bit_a]
    not     al                     
    mov     [not_result], al       
    setz    [not_flags]
    setc    [not_flags + 1]
    sets    [not_flags + 2]
    seto    [not_flags + 3]


; OUTPUT. Print the values that the program stored in memory.

print_results:
    PRINT_STRING "Registers (hex)"  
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

    pop     rbx                 
    xor     eax, eax                
    ret
