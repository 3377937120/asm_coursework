; 主程序模块：负责设置数据段、组织建表与计算流程、输出结果。
; 说明：不同 ASM 文件共享 CODESEG，因此跨文件过程使用近调用。




; EXTRN 只声明外部符号的类型，不重新分配这些变量的空间。
EXTRN Years:BYTE, MsgError:BYTE, MsgVersion:BYTE
EXTRN BuildTable:NEAR, CalcAverage:NEAR, PrintTable:NEAR

; 定义独立堆栈段，供过程调用与 PUSH/POP 使用。
STACKSEG SEGMENT PARA STACK 'STACK'
    DB 256 DUP (?)
STACKSEG ENDS

; 公共代码段名 CODESEG 与其他模块一致，链接器可以合并。
CODESEG SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:CODESEG
PUBLIC START

; EXE 入口从 DOS 返回无需 RET；程序最后用 4C00H 退出。
START PROC FAR
    
    ; 实际把数据段地址装入 DS；ASSUME 本身不会修改段寄存器。
    mov ax, SEG Years
    mov ds, ax

    ; 先输出版本标识，便于判断是否运行了新编译的 EXE。
    mov dx, OFFSET MsgVersion
    mov ah, 09h
    int 21h

    ; 第一步：复制原始数据到每行十六字节的表格。
    call BuildTable
    ; 第二步：计算二十一年的整数人均收入，过程通过 CF 返回状态。
    call CalcAverage
    ; JC 检查 CF：若除数为零或商溢出，则转入错误提示。
    jc MAIN_DIV_ERROR

    ; 第三步：读取表格并以十进制格式逐行显示。
    call PrintTable
    jmp SHORT MAIN_EXIT

; 这里只在计算过程设置 CF 后执行。
MAIN_DIV_ERROR:
    mov dx, OFFSET MsgError
    mov ah, 09h
    int 21h

; 使用 DOS 21H 的 4CH 功能正常结束程序。
MAIN_EXIT:
    mov ax, 4C00h
    int 21h
START ENDP

CODESEG ENDS
END START
