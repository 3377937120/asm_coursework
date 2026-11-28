; INPUT.ASM - 键盘输入模块；对外提供远过程，内部使用近过程读取数字
INCLUDE MACROS.INC

DATASEG SEGMENT PARA PUBLIC 'DATA'
    EXTRN InputBuffer:BYTE
    EXTRN PromptYear:BYTE, PromptMonth:BYTE, ErrorText:BYTE, CRLF:BYTE
DATASEG ENDS

INPUTCODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:INPUTCODE, DS:DATASEG

    PUBLIC ReadYear, ReadMonth

; 年份输入接口：远过程；成功时用 AX 返回 1900～2099，错误时重新提示
ReadYear PROC FAR
YR_RETRY:
    MOV DX, OFFSET PromptYear
    CALL ReadUnsigned16          ; 同文件、同代码段的近调用：只压入返回偏移地址
    JC YR_BAD
    CMP AX, 1900
    JB YR_BAD
    CMP AX, 2099
    JA YR_BAD
    RETF                         ; 远返回：依次恢复返回偏移地址和返回段地址
YR_BAD:
    DOS_PUTS ErrorText
    JMP YR_RETRY
ReadYear ENDP

; 月份输入接口：远过程；成功时用 AX 返回 1～12，错误时重新提示
ReadMonth PROC FAR
MO_RETRY:
    MOV DX, OFFSET PromptMonth
    CALL ReadUnsigned16
    JC MO_BAD
    CMP AX, 1
    JB MO_BAD
    CMP AX, 12
    JA MO_BAD
    RETF
MO_BAD:
    DOS_PUTS ErrorText
    JMP MO_RETRY
ReadMonth ENDP

; ReadUnsigned16 是近过程，负责读取一行无符号十进制整数
; 输入：DS:DX 指向以 '$' 结尾的提示字符串
; 输出：成功时 AX 为 0～65535、进位标志位 CF 为 0；失败时 CF 为 1
; 寄存器保护：BX、CX、DX、SI、DI、BP 在返回前恢复
ReadUnsigned16 PROC NEAR
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    MOV AH, 09H
    INT 21H                      ; 显示调用者传入的提示字符串

    MOV BYTE PTR InputBuffer+1, 0
    MOV DX, OFFSET InputBuffer
    MOV AH, 0AH
    INT 21H                      ; 读取整行文字；输入缓冲区不会自动追加 '$'
    DOS_NL                       ; 额外输出回车和换行，保证终端显示整齐

    MOV CL, BYTE PTR InputBuffer+1
    XOR CH, CH
    JCXZ RU_BAD                  ; 空字符串不是合法的十进制整数

    MOV SI, OFFSET InputBuffer+2
    XOR BX, BX                   ; BX 保存当前累计的整数值
    MOV DI, 10                   ; 十进制累加公式：原值乘以 10，再加当前数字
RU_NEXT:
    MOV AL, [SI]
    CMP AL, '0'
    JB RU_BAD
    CMP AL, '9'
    JA RU_BAD
    SUB AL, '0'
    XOR AH, AH
    MOV BP, AX                   ; 暂存当前数字，其范围为 0～9

    MOV AX, BX
    MUL DI                       ; 乘法结果在 DX:AX 中；DX 非零表示超过 16 位范围
    OR DX, DX
    JNZ RU_BAD
    ADD AX, BP
    JC RU_BAD                    ; 加法也要检查进位，避免结果溢出后回绕
    MOV BX, AX
    INC SI
    LOOP RU_NEXT

    MOV AX, BX
    CLC                          ; 读取成功，清除进位标志位
    JMP RU_DONE
RU_BAD:
    XOR AX, AX
    STC                          ; 读取失败，设置进位标志位
RU_DONE:
    POP BP                       ; 弹出寄存器不会改变进位标志位
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    RET                          ; 近返回：只恢复返回偏移地址
ReadUnsigned16 ENDP
INPUTCODE ENDS
END
