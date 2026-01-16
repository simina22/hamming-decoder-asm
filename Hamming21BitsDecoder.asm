.MODEL SMALL
.386

.STACK 100h

.DATA

txtIntro         DB  'Hamming Assembly',13,10
                 DB  'Input:',13,10,'$'

txtBadInput      DB  13,10,'Invalid entry detected.',13,10,'$'
txtClean         DB  13,10,'No error.',13,10,'$'
txtErrFound      DB  13,10,'Single-bit error at index: $'
txtTooMany       DB  13,10,'Cannot fix: multiple errors discovered.',13,10,'$'
txtOutputData    DB  13,10,'Extracted 16 data bits are: $''

storageArray     DB  21 DUP(?)    ; store input bits

r1 DB ?  ; syndrome bit 1
r2 DB ?  ; syndrome bit 2
r3 DB ?  ; syndrome bit 3
r4 DB ?  ; syndrome bit 4
r5 DB ?  ; syndrome bit 5

location DW ?  ; error position (1-based)

.CODE

; ------------------------------------------------------------
; ProgramBegin:
; ------------------------------------------------------------
ProgramBegin PROC
    MOV AX, @DATA
    MOV DS, AX

    ; Clear screen
    MOV AX, 3
    INT 10h

    ; Print introduction
    LEA DX, txtIntro
    MOV AH, 9
    INT 21h

    ; Get 21 bits from keyboard
    CALL Receive21Bits
    JC   show_bad_input

    ; Calculate the 5-bit syndrome
    CALL FindSyndrome

    ; Check errors and correct if needed
    CALL ErrorCheckFix

    ; If single or no error => show 16 bits
    CALL Reveal16Bits

    ; End program
    MOV AH, 4Ch
    INT 21h

show_bad_input:
    LEA DX, txtBadInput
    MOV AH, 9
    INT 21h

    MOV AH, 4Ch
    INT 21h

ProgramBegin ENDP


; ------------------------------------------------------------
; Receive21Bits:
; Reads exactly 21 bits ('0'/'1'), saving in storageArray[0..20].
; Sets CF=1 if input is invalid or not long enough.
; ------------------------------------------------------------
Receive21Bits PROC
    MOV CX, 21
    XOR SI, SI

next_bit:
    MOV AH, 1
    INT 21h      ; read single char into AL

    CMP AL, 13   ; if user hits Enter too early
    JE  short_input

    ; Ensure AL is '0' or '1'
    CMP AL, '0'
    JB  invalid
    CMP AL, '1'
    JA  invalid

    ; Convert char '0'/'1' => numeric 0/1
    SUB AL, '0'
    MOV [storageArray + SI], AL

    INC SI
    LOOP next_bit

    CLC
    RET

short_input:
invalid:
    STC
    RET
Receive21Bits ENDP


; ------------------------------------------------------------
; FindSyndrome:
; Clears r1..r5, loops all bits, and XOR them conditionally
; based on the bit's position (1-based).
; ------------------------------------------------------------
FindSyndrome PROC
    MOV BYTE PTR r1, 0
    MOV BYTE PTR r2, 0
    MOV BYTE PTR r3, 0
    MOV BYTE PTR r4, 0
    MOV BYTE PTR r5, 0

    MOV CX, 21
    XOR SI, SI

loop_synd:
    MOV AL, [storageArray + SI]
    MOV BX, SI
    INC BX  ; 1-based index

    TEST BX, 1
    JZ  skipr1
    XOR r1, AL
skipr1:

    TEST BX, 2
    JZ  skipr2
    XOR r2, AL
skipr2:

    TEST BX, 4
    JZ  skipr3
    XOR r3, AL
skipr3:

    TEST BX, 8
    JZ  skipr4
    XOR r4, AL
skipr4:

    TEST BX, 16
    JZ  skipr5
    XOR r5, AL
skipr5:

    INC SI
    LOOP loop_synd
    RET
FindSyndrome ENDP


; ------------------------------------------------------------
; ErrorCheckFix:
; 1) Combine r5..r1 into location
; 2) If zero => no error
; 3) If not => flip the indicated bit, re-check syndrome
;    If still not zero => multiple errors
; ------------------------------------------------------------
ErrorCheckFix PROC
    XOR AX, AX

    MOV AL, r1
    MOV BL, r2
    SHL BL, 1
    ADD AL, BL

    MOV BL, r3
    SHL BL, 2
    ADD AL, BL

    MOV BL, r4
    SHL BL, 3
    ADD AL, BL

    MOV BL, r5
    SHL BL, 4
    ADD AL, BL

    MOV [location], AX

    CMP AX, 0
    JE  no_problem

    ; There's an error, show location
    LEA DX, txtErrFound
    MOV AH, 9
    INT 21h

    MOV AX, [location]
    CALL PrintDecimal

    ; Flip that bit
    DEC AX
    MOV SI, AX
    XOR BYTE PTR [storageArray + SI], 1

    ; Recompute syndrome
    CALL FindSyndrome

    ; Build new value
    XOR AX, AX
    MOV AL, r1
    MOV BL, r2
    SHL BL, 1
    ADD AL, BL

    MOV BL, r3
    SHL BL, 2
    ADD AL, BL

    MOV BL, r4
    SHL BL, 3
    ADD AL, BL

    MOV BL, r5
    SHL BL, 4
    ADD AL, BL

    CMP AL, 0
    JE  fixed_ok

    ; Not corrected => revert and show multiple error
    MOV AX, [location]
    DEC AX
    MOV SI, AX
    XOR BYTE PTR [storageArray + SI], 1

    LEA DX, txtTooMany
    MOV AH, 9
    INT 21h

    MOV AH, 4Ch
    INT 21h

fixed_ok:
    ; Single error corrected
    RET

no_problem:
    LEA DX, txtClean
    MOV AH, 9
    INT 21h
    RET
ErrorCheckFix ENDP


; ------------------------------------------------------------
; Reveal16Bits:
; Print out the 16 data bits skipping parity positions 1,2,4,8,16.
; ------------------------------------------------------------
Reveal16Bits PROC
    LEA DX, txtOutputData
    MOV AH, 9
    INT 21h

    MOV CX, 21
    XOR SI, SI

data_loop:
    MOV BX, SI
    INC BX

    ; skip parity indices
    CMP BX, 1
    JE  skip_dat
    CMP BX, 2
    JE  skip_dat
    CMP BX, 4
    JE  skip_dat
    CMP BX, 8
    JE  skip_dat
    CMP BX, 16
    JE  skip_dat

    MOV DL, [storageArray + SI]
    ADD DL, '0'
    MOV AH, 2
    INT 21h

skip_dat:
    INC SI
    LOOP data_loop

    ; newline
    MOV DL, 13
    MOV AH, 2
    INT 21h
    MOV DL, 10
    MOV AH, 2
    INT 21h

    RET
Reveal16Bits ENDP


; ------------------------------------------------------------
; PrintDecimal:
; Shows AX in decimal (unsigned) using DOS AH=2.
; ------------------------------------------------------------
PrintDecimal PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV BX, 10
    MOV CX, 0

divide_loop:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    TEST AX, AX
    JNZ divide_loop

out_loop:
    POP DX
    ADD DL, '0'
    MOV AH, 2
    INT 21h
    LOOP out_loop

    POP DX
    POP CX
    POP BX
    POP AX
    RET
PrintDecimal ENDP

END ProgramBegin
