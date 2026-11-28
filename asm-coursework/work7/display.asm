; DISPLAY.ASM - 日历显示模块；演示跨对象文件但同代码段的近调用
INCLUDE MACROS.INC

DATASEG SEGMENT PARA PUBLIC 'DATA'
    EXTRN YearValue:WORD, MonthValue:WORD
    EXTRN FirstWeekday:WORD, DaysThisMonth:WORD
    EXTRN MonthNameTable:WORD, WeekHeader:BYTE, CRLF:BYTE
DATASEG ENDS

; ★ 与 PRINT.ASM 使用完全相同的段名称和组合属性
; 链接器会把两个对象文件中的 OUTPUTCODE 合并为同一个代码段
OUTPUTCODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:OUTPUTCODE, DS:DATASEG
    PUBLIC ShowCalendar
    EXTRN PrintU16:NEAR, PrintCell:NEAR, PutChar:NEAR

ShowCalendar PROC FAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV AX, YearValue
    CALL PrintU16                 ; 跨文件、同代码段的近调用：代码段寄存器 CS 不变
    MOV DL, ' '
    CALL PutChar

    MOV BX, MonthValue
    DEC BX
    SHL BX, 1                    ; 每个月份名称的地址表项占 2 字节
    MOV DX, MonthNameTable[BX]   ; 从数据段中取出月份名称字符串的偏移地址
    MOV AH, 09H
    INT 21H
    DOS_NL
    DOS_PUTS WeekHeader

    MOV CX, FirstWeekday
DC_PAD_LOOP:
    JCXZ DC_PAD_DONE
    MOV DL, ' '
    CALL PutChar
    MOV DL, ' '
    CALL PutChar
    MOV DL, ' '
    CALL PutChar                  ; 月初之前每空缺一个星期列，就补三个空格
    LOOP DC_PAD_LOOP

DC_PAD_DONE:
    MOV BX, FirstWeekday         ; BX 表示当前星期列，取值为 0～6
    MOV SI, 1                    ; SI 表示当前准备输出的日期
DC_DAY_LOOP:
    CMP SI, DaysThisMonth
    JA DC_END
    MOV AX, SI
    CALL PrintCell               ; 调用另一个对象文件提供的段内近过程
    INC SI
    INC BX
    CMP BX, 7
    JB DC_DAY_LOOP
    DOS_NL                       ; 打印完星期六后，换到下一行
    XOR BX, BX
    JMP DC_DAY_LOOP

DC_END:
    CMP BX, 0                    ; 最后一周如果还未换行，就补一个换行
    JE DC_RETURN
    DOS_NL
DC_RETURN:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RETF                          ; 远返回主程序，恢复调用前的代码段与指令偏移地址
ShowCalendar ENDP
OUTPUTCODE ENDS
END
