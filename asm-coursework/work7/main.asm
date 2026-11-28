; MAIN.ASM - 程序入口；通过外部符号声明和远调用访问独立代码段
INCLUDE MACROS.INC

DATASEG SEGMENT PARA PUBLIC 'DATA'
    EXTRN YearValue:WORD, MonthValue:WORD
    EXTRN HeaderText:BYTE, CRLF:BYTE
DATASEG ENDS

STACKSEG SEGMENT PARA STACK 'STACK'
    DB 512 DUP(?)                   ; 由可执行文件装载器设置初始栈段和栈顶指针
STACKSEG ENDS

MAINCODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:MAINCODE, DS:DATASEG, SS:STACKSEG

    EXTRN ReadYear:FAR, ReadMonth:FAR
    EXTRN CalcCalendar:FAR, ShowCalendar:FAR

START:
    MOV AX, DATASEG
    MOV DS, AX                     ; 共享数据段只初始化一次，各模块调用时保持数据段寄存器不变

    DOS_PUTS HeaderText            ; 宏在汇编阶段展开为指令，不会产生过程调用

    CALL ReadYear                  ; 跨文件、跨代码段的远调用：栈中保存返回的段地址和偏移地址
    MOV YearValue, AX

    CALL ReadMonth
    MOV MonthValue, AX

    DOS_NL
    CALL CalcCalendar              ; 计算月初星期和本月天数，结果写入共享数据段
    CALL ShowCalendar              ; 远调用输出模块，打印完整月历

    MOV AX, 4C00H
    INT 21H                        ; 调用操作系统功能，正常结束程序
MAINCODE ENDS
END START
