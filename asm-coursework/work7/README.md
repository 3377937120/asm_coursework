## 这次作业真正要解决的问题

这次我把原来集中在一个文件中的日历功能拆成了六个模块：`main.asm` 负责控制流程，`data.asm` 定义共享数据，`input.asm` 负责输入，`calc.asm` 负责日期计算，`display.asm` 负责排版，`print.asm` 提供数字和字符输出。刚开始我以为“多模块”只是把代码分开存放，后来才意识到，每个 ASM 文件会分别生成 OBJ 文件；能否正常运行，关键在于链接器是否能解析跨文件符号，以及过程调用和返回时段地址、偏移地址是否匹配。

## 问题一：源文件分开后，为什么主模块找不到其他模块的变量和过程？

最初容易犯的错误，是认为只要在 `main.asm` 中写出 `CALL ReadYear`，汇编器就能自动去 `input.asm` 寻找这个过程。实际上，每个源文件独立汇编，汇编 `main.asm` 时并不知道 `ReadYear` 的最终地址，只能保留一个等待链接器解析的外部引用。如果漏掉对应的 OBJ 文件，链接阶段就会出现无法解析外部符号的问题。

我在代码里区分了两个声明：定义方使用 `PUBLIC` 导出符号，使用方通过 `EXTRN` 声明符号及类型。例如，`input.asm` 中有 `PUBLIC ReadYear, ReadMonth`，而 `main.asm` 中有 `EXTRN ReadYear:FAR, ReadMonth:FAR`；`data.asm` 真正分配 `YearValue DW 0`，其他模块仅写 `EXTRN YearValue:WORD`，不会重复分配存储空间。最后让链接器合并 `MAIN.OBJ`、`DATA.OBJ`、`INPUT.OBJ`、`CALC.OBJ`、`DISPLAY.OBJ` 和 `PRINT.OBJ`，这些跨模块引用才能对应到实际地址。

这让我理解了一个以前不清楚的区别：汇编负责把每个模块翻译成目标代码，链接负责把不同模块中“尚未确定的地址”连接起来。因此，排错也要分清是单个文件的语法错误，还是链接时的外部符号错误。

## 问题二：共享变量已经声明了，为什么还可能读到错误的数据？

多模块程序最容易忽略的不是变量名，而是DS 寄存器到底指向哪个段。本程序中的共享变量放在 `DATASEG SEGMENT PARA PUBLIC 'DATA'` 中，各文件使用相同的数据段名和段组合属性，使链接器能够把它们关联到同一个逻辑数据段。`main.asm` 进入程序后执行 `MOV AX, DATASEG` 和 `MOV DS, AX`，之后输入、计算、显示模块都以这个 DS 访问共享数据。

我以前把 `ASSUME DS:DATASEG` 理解成给 DS 赋值，实际并不是。`ASSUME` 只告诉汇编器如何解释内存操作数，不会产生设置 DS 的机器指令。如果遗漏主程序中的 DS 初始化，`MOV YearValue, AX` 或 `MOV DX, OFFSET PromptYear` 即使能通过汇编，也可能访问错误的内存。解决思路是：共享数据只在 `data.asm` 定义一次；跨模块用 `EXTRN` 引用；由入口程序实际初始化 DS；各子程序遵守不随意破坏 DS 的约定。

## 问题三：跨文件调用是不是都应该使用远调用？

这是本次实验中最有收获的地方。我原来把“跨文件”和“跨段”当成一回事，阅读代码后才发现二者不同：近调用还是远调用，取决于目标过程是否与调用者位于同一个代码段，而不是它们是否写在同一个 ASM 文件里。

在本程序中，`main.asm` 使用 `MAINCODE`，`input.asm` 使用 `INPUTCODE`，`calc.asm` 使用 `CALCCODE`，所以 `main.asm` 调用 `ReadYear`、`CalcCalendar` 时需要 `FAR` 调用。以 `CALL ReadYear` 为例，CPU 不仅要保存返回 IP，还要保存返回 CS：执行远调用后，SP 因保存两个字而减少 4 字节；返回时 `RETF` 依次恢复 IP、CS，SP 增加 4 字节。如果把这种过程误写成普通 `RET`，栈上会遗留返回段地址，后续返回位置和栈内容就可能错乱。

但 `display.asm` 和 `print.asm` 虽然是两个不同文件，却都声明 `OUTPUTCODE SEGMENT PARA PUBLIC 'CODE'`。链接后它们属于同一代码段，因此 `display.asm` 可声明 `EXTRN PrintCell:NEAR` 并直接 `CALL PrintCell`。此时只保存返回 IP，SP 减少 2 字节；`RET` 只恢复 IP，CS 保持不变。不同 OBJ 文件之间完全可以进行近调用，这是我在这次多模块作业中纠正的一个关键误解。

## 问题四：宏和子程序看起来都能“复用代码”，为什么处理方式不同？

本程序的 `MACROS.INC` 定义了 `DOS_PUTS` 和 `DOS_NL`。`main.asm`、`input.asm`、`display.asm` 通过 `INCLUDE MACROS.INC` 引入定义。起初我把宏文件也当作需要生成 OBJ 的模块，后来发现宏是在汇编阶段直接展开到使用位置的，例如 `DOS_PUTS HeaderText` 会展开为设置 DX、AH 并执行 `INT 21H` 的指令，所以 `MACROS.INC` 不必单独汇编，也不需要通过 `PUBLIC/EXTRN` 链接宏名。

与之相对，`PrintCell` 是真实的过程，只存放一份机器代码，调用时执行 `CALL`，结束时用 `RET` 返回。宏的好处是写起来简洁，但每用一次就会展开一次，并且这里的 `DOS_PUTS` 会改动 AX、DX；不能因为它写起来像函数，就以为寄存器一定会自动恢复。需要特别注意：宏中的 `INT 21H` 本身还会触发中断调用机制，但这不等同于“调用 DOS_PUTS 过程”。