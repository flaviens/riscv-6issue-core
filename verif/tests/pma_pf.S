# pma_pf.S - 预取不能去 PMA 不可访问的地址 (0x4000_0000 起没有设备)：读会一直送到 AXI，互连不应答时 MSHR 就占住不放
#   M 态裸机：1) 陷入的 store；2) 只在错误路径上的 store；3) 循环里的 load，每次 +128 B，全部陷入 (训练步长预取)
#   软件看不到预取，由 o6_lsu 的断言 "预取了不可访问的地址" 判 FAIL；软件只核对陷入次数 (1 + 8)
    .section .text.init
    .globl _start
_start:
    la    t0, trap
    csrw  mtvec, t0
    li    s0, 0
    li    s1, 0x40000000
    li    s2, 0x40001000
    li    s3, 0x40002000
    .macro GAP                     # 等前面的访问都做完
    li    t6, 200
9:  addi  t6, t6, -1
    bnez  t6, 9b
    fence
    .endm
    GAP
    sd    zero, 0(s1)              # 1) 原因 7
    GAP
    li    t1, 1000                 # 2) 分支等除法，跳；后面的 store 不执行
    li    t2, 7
    .rept 6
    div   t1, t1, t2
    addi  t1, t1, 1000
    .endr
    bnez  t1, 1f
    sd    zero, 0(s2)
    nop
    nop
1:  GAP
    li    t3, 8                    # 3) 原因 5，8 次
2:  ld    a0, 0(s3)
    addi  s3, s3, 128
    addi  t3, t3, -1
    bnez  t3, 2b
    GAP
    li    t6, 1
    li    t0, 9
    beq   s0, t0, 3f
    li    t6, 3
3:  la    t5, tohost
    sd    t6, 0(t5)
4:  j     4b

    .align 2
trap:
    csrr  t6, mepc
    addi  t6, t6, 4
    csrw  mepc, t6
    addi  s0, s0, 1
    mret

    .section .tohost, "aw", @progbits
    .align 6
    .globl tohost
tohost: .dword 0
    .align 6
    .globl fromhost
fromhost: .dword 0
