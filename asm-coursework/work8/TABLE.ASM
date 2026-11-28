; 表格模块：将原始数据按每行十六字节复制到独立 TABLESEG。
; 每行布局：0至3 年份，4 空格，5至8 收入，9 空格，10至11 人数，12 空格，13至14 人均收入，15 空格。







; TABLESEG 是另一段内存，不能直接使用 DS 中原始数据的偏移访问。
TABLESEG SEGMENT PARA PUBLIC 'DATA'
PUBLIC TableData
; 一次分配二十一行，每行十六字节，共三百三十六字节。
TableData DB 21 DUP (16 DUP (' '))
TABLESEG ENDS

; 显式声明外部变量类型，供汇编器检查访问操作数。
EXTRN Years:BYTE, Income:DWORD, Employees:WORD

CODESEG SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:CODESEG
PUBLIC BuildTable

; 近过程入口；保存会修改的通用寄存器及段寄存器。
BuildTable PROC NEAR
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp
    push ds
    push es

    ; DS 指向 DATASEG，ES 指向 TABLESEG，分别读取源数据与写入目标表。
    mov ax, SEG Years
    mov ds, ax
    mov ax, SEG TableData
    mov es, ax

    ; SI 指向年份，BX 指向收入，BP 指向人数，DI 指向表格当前写入位置。
    mov si, OFFSET Years
    mov bx, OFFSET Income
    mov bp, OFFSET Employees
    mov di, OFFSET TableData
    mov cx, 21

; 处理一条记录，循环二十一轮。
BT_ROW:
    
    ; 先填满一行空格，避免未初始化区域出现不可预期内容。
    mov dx, 16
BT_FILL:
    mov al, ' '
    mov es:[di], al
    inc di
    dec dx
    jnz BT_FILL
    sub di, 16

    
    ; 逐字节复制四个年份字符，写入当前行偏移 0 至 3。
    mov al, ds:[si]
    mov es:[di], al
    inc si
    inc di
    mov al, ds:[si]
    mov es:[di], al
    inc si
    inc di
    mov al, ds:[si]
    mov es:[di], al
    inc si
    inc di
    mov al, ds:[si]
    mov es:[di], al
    inc si
    inc di

    
    inc di
    ; 收入是四字节数据，分低字与高字两次复制到偏移 5 至 8。
    mov ax, ds:[bx]
    mov es:[di], ax
    add di, 2
    mov ax, ds:[bx+2]
    mov es:[di], ax
    add di, 2
    add bx, 4

    
    inc di
    ; 复制两字节员工人数到偏移 10 至 11。
    mov ax, ds:[bp]
    mov es:[di], ax
    add bp, 2
    add di, 2

    
    inc di
    ; 先清零人均收入字段，留待 CALC.ASM 写入最终结果。
    mov word ptr es:[di], 0
    add di, 2

    
    inc di
    ; LOOP 自动减少 CX，处理完全部记录后结束。
    loop BT_ROW

    ; 按入栈相反的顺序恢复寄存器，避免破坏调用方的段环境。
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
BuildTable ENDP

CODESEG ENDS
END
