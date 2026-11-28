; CALC.ASM - 日期计算模块：对外提供远过程，内部使用两个近过程

DATASEG SEGMENT PARA PUBLIC 'DATA'
    EXTRN YearValue:WORD, MonthValue:WORD
    EXTRN FirstWeekday:WORD, DaysThisMonth:WORD
    EXTRN MonthDayTable:BYTE
DATASEG ENDS

CALCCODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CALCCODE, DS:DATASEG
    PUBLIC CalcCalendar

; CalcCalendar 是远过程，把计算结果写入共享数据段
; FirstWeekday 的范围为 0～6；DaysThisMonth 的范围为 28～31
; 已知 1900 年 1 月 1 日是星期一，因此星期初值取 1，星期日记为 0
; 每经过一个平年向前偏移 1 天，闰年偏移 2 天；月份天数按模 7 累加
CalcCalendar PROC FAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV SI, 1                     ; 1900 年 1 月 1 日为星期一
    MOV BX, 1900
CC_YEAR_LOOP:
    CMP BX, YearValue
    JAE CC_MONTH_SETUP
    INC SI                        ; 平年经过 365 天，星期向前偏移 1 天
    MOV AX, BX
    CALL IsLeap                   ; 同段近调用：用 AX 传入年份，并通过 AX 返回闰年标记
    ADD SI, AX                    ; 若为闰年，则再多偏移 1 天
    CMP SI, 7
    JB CC_YEAR_OK
    SUB SI, 7                     ; 此时 SI 最大为 8，减去一次 7 即可
CC_YEAR_OK:
    INC BX
    JMP CC_YEAR_LOOP

CC_MONTH_SETUP:
    MOV BX, 1
CC_MONTH_LOOP:
    CMP BX, MonthValue
    JAE CC_DONE_WEEKDAY
    MOV CX, BX                    ; 调用月份天数过程时，在 CX 中传入月份
    CALL GetMonthDays
    ADD SI, AX
    MOV AX, SI
    XOR DX, DX                    ; 进行 16 位无符号除法前，要正确设置被除数的高 16 位
    MOV CX, 7
    DIV CX                        ; 余数保存在 DX，即星期编号 0～6
    MOV SI, DX
    INC BX
    JMP CC_MONTH_LOOP

CC_DONE_WEEKDAY:
    MOV FirstWeekday, SI
    MOV CX, MonthValue
    CALL GetMonthDays
    MOV DaysThisMonth, AX

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RETF
CalcCalendar ENDP

; GetMonthDays 是近过程：CX 传入月份 1～12，AX 返回当月天数 28～31
GetMonthDays PROC NEAR
    PUSH BX
    PUSH SI
    MOV SI, OFFSET MonthDayTable
    MOV BX, CX
    DEC BX
    MOV AL, [SI+BX]              ; 查月份天数表：一月份的索引为 0
    XOR AH, AH
    CMP CX, 2
    JNE GMD_DONE
    PUSH AX                      ; 保存二月份原有的 28 天，防止被闰年判断过程覆盖
    MOV AX, YearValue
    CALL IsLeap
    MOV BX, AX                    ; BX 保存闰年标记，闰年为 1，否则为 0
    POP AX
    ADD AX, BX                   ; 闰年的二月份增加一天
GMD_DONE:
    POP SI
    POP BX
    RET
GetMonthDays ENDP

; IsLeap 是近过程：AX 传入年份，AX 返回 1 表示闰年、0 表示平年
; 判断规则：年份能被 400 整除，或者能被 4 整除但不能被 100 整除
IsLeap PROC NEAR
    PUSH BX
    PUSH CX
    PUSH DX
    MOV BX, AX

    MOV CX, 400
    XOR DX, DX
    DIV CX
    OR DX, DX
    JZ IL_YES

    MOV AX, BX
    MOV CX, 100
    XOR DX, DX
    DIV CX
    OR DX, DX
    JZ IL_NO

    MOV AX, BX
    MOV CX, 4
    XOR DX, DX
    DIV CX
    OR DX, DX
    JZ IL_YES
IL_NO:
    XOR AX, AX
    JMP IL_EXIT
IL_YES:
    MOV AX, 1
IL_EXIT:
    POP DX
    POP CX
    POP BX
    RET
IsLeap ENDP
CALCCODE ENDS
END
