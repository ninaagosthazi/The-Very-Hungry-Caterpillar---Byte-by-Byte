.equ FB,      0x20000000
.equ PAL,     0x21000000
.equ PRESENT, 0x21001008
.equ W,       128

.text

li sp, 0x20010000

call color

li a0, 64
li a1, 9
li a2, 48
li a3, 6
li a4, 2
#stop_cat is end screen/hitting wall

cat_right:
    call show
    li a5, 500
    call delay
    call draw_func
    call show
    li a5, 500
    li a4, 0
    call delay
    call draw_func

    add t0, a0, a1
    addi t0, t0, -1
    li t1, 126
    bgt t0, t1, stop_cat

    li t6, 1
    add a0, a0, t6
    li a4, 2
    call draw_func
    j cat_right

cat_left:
    call show
    li a5, 500
    call delay
    call draw_func
    call show
    li a5, 500
    li a4, 0
    call delay
    call draw_func

    ble a0, zero, stop_cat

    li t6, -1
    add a0, a0, t6
    li a4, 2
    call draw_func
    j cat_left

cat_down:
    call show
    li a5, 500
    call delay
    call draw_func
    call show
    li a5, 500
    li a4, 0
    call delay
    call draw_func

    add t0, a2, a3
    addi t0, t0, -1
    li t1, 96
    bge t0, t1, stop_cat
    li t6, 1
    add a2, a2, t6
    li a4, 2
    call draw_func
    j cat_down

cat_up:
    call show
    li a5, 500
    call delay
    call draw_func
    call show
    li a5, 500
    li a4, 0
    call delay
    call draw_func

    ble a2, zero, stop_cat

    li t6, -1
    add a2, a2, t6
    li a4, 2
    call draw_func
    j cat_up
stop_cat:
    j stop_cat

delay:
    addi a5, a5, -1
    bnez a5, delay
    ret

color:
    li t0, PAL
    li t1, 0x449D44
    sw t1, 0(t0)
    li t1, 0x66BF55
    sw t1, 4(t0)
    li t1, 0x375F38
    sw t1, 8(t0)
    li t1, 0xFFA500
    sw t1, 12(t0)
    ret

show:
    li t0, PRESENT
    li t1, 1
    sw t1, 0(t0)
    ret

draw_func:
    addi sp, sp, -28
    sw a0, 0(sp)
    sw a1, 4(sp)
    sw a2, 8(sp)
    sw a3, 12(sp)
    sw a4, 16(sp)
    sw t0, 20(sp)
    sw t1, 24(sp)

    mv t1, a2
    add t3, t1, a3

y_check:
    beq t1, t3, end
    mv t0, a0
    add t2, t0, a1

convert:
    beq t0, t2, next_y
    li t5, W
    mul t6, t1, t5
    add t6, t6, t0
    li t4, FB
    add t6, t6, t4
    sb a4, 0(t6)
    addi t0, t0, 1
    j convert

next_y:
    addi t1, t1, 1
    j y_check

end:
    lw a0, 0(sp)
    lw a1, 4(sp)
    lw a2, 8(sp)
    lw a3, 12(sp)
    lw a4, 16(sp)
    lw t0, 20(sp)
    lw t1, 24(sp)
    addi sp, sp, 28
    ret
flip_func:
    mv t0, a1
    mv a1, a3
    mv a3, t0
    ret