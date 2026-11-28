; 计算模块：收入为双字，人数为字，计算得到整数人均收入。
; 通过进位标志 CF 报告异常：CF 为零表示成功，为一表示除数为零或商溢出。









; 从 DATA.ASM 引用总收入与员工人数，不重复创建数组。
EXTRN Income:DWORD, Employees:WORD
; 计算结果要写入 TABLESEG，每行的偏移 13 至 14。
EXTRN TableData:BYTE

CODESEG SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:CODESEG
PUBLIC CalcAverage

; 本过程用 CF 传递是否成功，故返回前不能用修改标志位的指令。
CalcAverage PROC NEAR
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp
    push ds
    push es

    ; DS 用来读取 DATASEG，ES 用来写入 TABLESEG。
    mov ax, SEG Income
    mov ds, ax
    mov ax, SEG TableData
    mov es, ax

    mov si, OFFSET Income
    mov di, OFFSET Employees
    mov bp, OFFSET TableData
    mov cx, 21

; 逐年处理一条记录。
CA_ROW:
    
    ; 读取 DWORD 收入：AX 为低十六位，DX 为高十六位。
    mov ax, ds:[si]
    mov dx, ds:[si+2]

    
    ; BX 保存当前年的 WORD 员工人数，作为十六位除数。
    mov bx, ds:[di]

    
    ; 使用 OR 检查除数是否为零，防止 DIV 产生除零异常。
    or bx, bx
    jz CA_ERROR

    
    ; 若 DX 大于等于 BX，则商放不进 AX，必须禁止执行 DIV。
    cmp dx, bx
    jae CA_ERROR

    
    ; 无符号除法：DX:AX 除以 BX，商放 AX，余数放 DX。
    div bx

    
    ; 将整数人均收入写入当前行第 13 至 14 字节。
    mov es:[bp+13], ax

    ; 收入指针前进四字节，人数前进两字节，表格指针前进十六字节。
    add si, 4
    add di, 2
    add bp, 16
    loop CA_ROW

    ; 所有年份计算成功后清除 CF，通知主模块。
    clc
    jmp SHORT CA_EXIT

; 发现异常时设置 CF，由主模块统一显示错误信息。
CA_ERROR:
    stc

; POP 不影响进位标志，因此返回时 CF 状态得以保留。
CA_EXIT:
    pop es
    pop ds
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
CalcAverage ENDP

CODESEG ENDS
END
