; PRINT.ASM - 字符和数字输出工具；与显示模块合并到同一个代码段

OUTPUTCODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:OUTPUTCODE
    PUBLIC PrintU16, PrintCell, PutChar

; PutChar 是近过程：DL 传入待打印字符，返回前恢复用到的通用寄存器
PutChar PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV AH, 02H
    INT 21H
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PutChar ENDP

; PrintU16 是近过程：AX 传入无符号整数，以十进制形式输出，零也能正常输出
PrintU16 PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV BX, 10
    XOR CX, CX
PU_DIV_LOOP:
    XOR DX, DX
    DIV BX                        ; 用十除法逐位取余，并把余数压栈，以便倒序输出
    PUSH DX
    INC CX
    OR AX, AX
    JNZ PU_DIV_LOOP
PU_OUT_LOOP:
    POP DX
    ADD DL, '0'
    CALL PutChar                  ; 同文件、同代码段的近调用
    LOOP PU_OUT_LOOP
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PrintU16 ENDP

; PrintCell 是近过程：AX 传入 1～31，每个日期固定占三列字符宽度
; 一位数输出为“空格、数字、空格”，两位数输出为“十位、个位、空格”
PrintCell PROC NEAR
    PUSH AX
    PUSH BX
    PUSH DX
    MOV BL, 10
    DIV BL                        ; 8 位除法：用 AX 除以 BL，商在 AL，余数在 AH
    MOV BH, AH
    CMP AL, 0
    JNE PC_TENS
    MOV DL, ' '
    CALL PutChar
    JMP PC_ONES
PC_TENS:
    ADD AL, '0'
    MOV DL, AL
    CALL PutChar
PC_ONES:
    MOV DL, BH
    ADD DL, '0'
    CALL PutChar
    MOV DL, ' '
    CALL PutChar
    POP DX
    POP BX
    POP AX
    RET
PrintCell ENDP
OUTPUTCODE ENDS
END
