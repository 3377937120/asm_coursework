; DATA.ASM - 所有模块共用的数据段，实际存储空间仅在这里分配

DATASEG SEGMENT PARA PUBLIC 'DATA'
    PUBLIC YearValue, MonthValue, FirstWeekday, DaysThisMonth
    PUBLIC PromptYear, PromptMonth, ErrorText, HeaderText
    PUBLIC InputBuffer, CRLF, WeekHeader, MonthDayTable, MonthNameTable

    YearValue      DW 0
    MonthValue     DW 0
    FirstWeekday   DW 0             ; 星期日记为 0、星期一记为 1，依次到星期六记为 6
    DaysThisMonth  DW 0

    ; 使用 DOS 的 21H 中断、0AH 功能读取一行；缓冲区包括容量、实际字符数和字符数据
    InputBuffer    DB 8, 0, 8 DUP(0)

    HeaderText DB 'Calendar / multiple modules', 13, 10, '$'
    PromptYear DB 'Please input year (1900-2099): $'
    PromptMonth DB 'Please input month (1-12): $'
    ErrorText DB 'Invalid input. Please retry.', 13, 10, '$'
    CRLF DB 13, 10, '$'
    WeekHeader DB 'Su Mo Tu We Th Fr Sa', 13, 10, '$'

    ; 普通年份各月份的天数；二月份在计算模块中额外判断闰年
    MonthDayTable DB 31,28,31,30,31,30,31,31,30,31,30,31

    JanName DB 'January$'
    FebName DB 'February$'
    MarName DB 'March$'
    AprName DB 'April$'
    MayName DB 'May$'
    JunName DB 'June$'
    JulName DB 'July$'
    AugName DB 'August$'
    SepName DB 'September$'
    OctName DB 'October$'
    NovName DB 'November$'
    DecName DB 'December$'

    ; 名称地址表的每一项都保存对应月份字符串在本数据段中的偏移地址
    MonthNameTable DW OFFSET JanName, OFFSET FebName, OFFSET MarName
                   DW OFFSET AprName, OFFSET MayName, OFFSET JunName
                   DW OFFSET JulName, OFFSET AugName, OFFSET SepName
                   DW OFFSET OctName, OFFSET NovName, OFFSET DecName
DATASEG ENDS
END
