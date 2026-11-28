; 显示模块：读取 TABLESEG 的二进制记录，转换为十进制字符输出。
; DX:AX 表示三十二位无符号数；十进制转换固定十轮以避免无限循环。







; 表格位于 TABLESEG，显示时通过 ES 访问。
EXTRN TableData:BYTE
; 十进制字符缓冲区在 DATASEG，转换时通过 DS 访问。
EXTRN NumBuf:BYTE

CODESEG SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:CODESEG
PUBLIC PrintTable




; 输出 CX 个空格，实现不同数字列之间的间距。
PrintSpaces PROC NEAR
; CX 为零时直接返回，避免多输出空格。
PS_LOOP:
    jcxz PS_DONE
    mov dl, ' '
    mov ah, 02h
    int 21h
    dec cx
    jmp SHORT PS_LOOP
PS_DONE:
    ret
PrintSpaces ENDP






; 输入：DX:AX 为无符号三十二位整数，BX 为最小输出列宽。
; DS 必须指向保存 NumBuf 的 DATASEG。
; 固定十轮可完整转换任意无符号三十二位整数。
; 输入 DX:AX 为三十二位无符号数、BX 为最小列宽；内部保护寄存器。
PrintDword PROC NEAR
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp

    ; BP 保存列宽；BX 改为十进制除数；缓冲区从末尾向前填写。
    mov bp, bx            ; 保存最小列宽
    mov bx, 10            ; 十进制除数
    mov si, 10            ; 固定转换十位数字
    mov di, 9             ; 从缓冲区末尾向前填写

; 固定执行十次，依次取得每个十进制个位，不依赖中途判断商是否为零。
PD_CONVERT:
    push ax              ; 暂存原被除数的低字
    mov ax, dx            ; 高字除以十
    xor dx, dx
    div bx               ; AX 为高字商，DX 为余数
    ; 保存高字除十后的商，待会儿作为下一轮的 DX 高字。
    mov cx, ax            ; 高字商
    pop ax               ; 恢复原低字
    div bx               ; 将高字余数与低字合成被除数，再除以十
    ; 第二次除法的余数范围为 0 至 9，加字符零得到 ASCII 数字。
    add dl, '0'          ; 余数转换成一个 ASCII 数字
    mov NumBuf[di], dl
    ; 恢复新被除数的高字；不能在此前用 OR DX,AX 破坏 DX。
    mov dx, cx            ; 新被除数的高字
    dec di
    dec si
    jnz PD_CONVERT

    xor si, si
; 跳过前导零，但最后一位零必须保留，以正确显示数字 0。
PD_LEADING:
    cmp si, 9            ; 至少保留末尾一位零
    jae PD_WIDTH
    cmp NumBuf[si], '0'
    jne PD_WIDTH
    inc si
    jmp SHORT PD_LEADING

; 先算有效位数；若小于指定最小宽度则补空格，达到右对齐。
PD_WIDTH:
    mov cx, 10
    sub cx, si            ; 有效十进制位数
    cmp bp, cx
    jbe PD_DIGITS
    mov di, bp
    sub di, cx            ; 需要补齐的空格数
; 逐个补齐前导空格。
PD_SPACES:
    mov dl, ' '
    mov ah, 02h
    int 21h
    dec di
    jnz PD_SPACES

; 依次将 NumBuf 中的有效数字输出到 DOS 控制台。
PD_DIGITS:
    mov dl, NumBuf[si]
    mov ah, 02h
    int 21h
    inc si
    cmp si, 10
    jb PD_DIGITS

    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
PrintDword ENDP




; 按每行十六字节读出二十一条记录，显示年份、收入、人数和人均收入。
PrintTable PROC NEAR
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp
    push es

    ; ES 用于读取表格，DS 保持指向存放 NumBuf 的原始数据段。
    mov ax, SEG TableData
    mov es, ax
    mov si, OFFSET TableData
    mov bp, 21

; 输出一行，BP 作为剩余行数计数器。
PT_ROW:
    
    mov cx, 6
    call PrintSpaces

    
    ; 年份不是数值而是四个 ASCII 字节，直接逐字符打印。
    mov di, si
    mov cx, 4
PT_YEAR:
    mov dl, es:[di]
    mov ah, 02h
    int 21h
    inc di
    loop PT_YEAR

    
    ; 收入字段由偏移 5 和 7 处的两个字组成 DX:AX。
    mov cx, 20
    call PrintSpaces
    mov ax, es:[si+5]
    mov dx, es:[si+7]
    mov bx, 7
    call PrintDword

    
    ; 员工人数是 WORD，因此要先将 DX 清零再调用转换过程。
    mov cx, 16
    call PrintSpaces
    mov ax, es:[si+10]
    xor dx, dx
    mov bx, 5
    call PrintDword

    
    ; 人均收入也为 WORD，最小显示宽度为三位。
    mov cx, 18
    call PrintSpaces
    mov ax, es:[si+13]
    xor dx, dx
    mov bx, 3
    call PrintDword

    
    ; 在 DOS 中先输出回车 CR 再输出换行 LF。
    mov dl, 13
    mov ah, 02h
    int 21h
    mov dl, 10
    mov ah, 02h
    int 21h

    ; 将表格指针移动到下一条十六字节记录。
    add si, 16
    dec bp
    jnz PT_ROW

    pop es
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
PrintTable ENDP

CODESEG ENDS
END
