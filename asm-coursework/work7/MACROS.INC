; ===================================================================
; MACROS.INC - 汇编期间展开的宏定义文件，不需要单独生成对象文件
; DOS_PUTS 要求数据段寄存器 DS 指向共享数据段，字符串以 '$' 结束
; 该宏会改变 AX、DX 和标志位；每次使用都会在当前位置展开指令
; ===================================================================

DOS_PUTS MACRO text_label
    MOV DX, OFFSET text_label
    MOV AH, 09H
    INT 21H
ENDM

DOS_NL MACRO
    DOS_PUTS CRLF
ENDM
