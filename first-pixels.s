.equ FB,      0x20000000
.equ PAL,     0x21000000
.equ PRESENT, 0x21001008
.equ W,       128

.text

li sp, 0x20010000

call color

li a0, 3
li a1, 3
li a2, 2
li a3, 3
#stop_cat should be end screen
cat_right:
    call show
    li a4, 500
    call delay
    call fruit_func
    call show
    li a4, 500
    li a3, 0
    call delay
    call fruit_func
    li t0, 128
    bge a0, t0, stop_cat
    li t6, 1
    add a0, a0, t6
    li a3, 3
    call fruit_func
    j cat_right
cat_left:
    call show
    li a4, 500
    call delay
    call fruit_func
    call show
    li a4, 500
    li a3, 0
    call delay
    call fruit_func
    li t0, 0
    bge a0, t0, stop_cat
    li t6, -1
    add a0, a0, t6
    li a3, 3
    call fruit_func
    j cat_left 
cat_down:
    call show
    li a4, 500
    call delay
    call fruit_func
    call show
    li a4, 500
    li a3, 0
    call delay
    call fruit_func
    li t0, 96
    bge a0, t0, stop_cat
    li t6, -1
    add a1, a1, t6
    li a3, 3
    call fruit_func
    j cat_down
cat_up:
    call show
    li a4, 500
    call delay
    call fruit_func
    call show
    li a4, 500
    li a3, 0
    call delay
    call fruit_func
    li t0, 0
    bge a0, t0, stop_cat
    li t6, 1
    add a1, a1, t6
    li a3, 3
    call fruit_func
    j cat_up

stop_cat:
    j stop_cat

delay:
    addi a4, a4, -1
    bnez a4, delay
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

fruit_func:
    addi sp, sp, -24
    sw a0, 0(sp)
    sw a1, 4(sp)
    sw a2, 8(sp)
    sw a3, 12(sp)
    sw t4, 16(sp)
    sw t5, 20(sp)
    mv t4, a0
    mv t5, a1
    mv t6, a2
    mv a4, a3
    mul a5, t6, t6
    sub a1, zero, t6

circle_y:
    bgt a1, t6, circle_done
    sub a0, zero, t6

circle_x:
    bgt a0, t6, next_y_center
    mul t0, a0, a0
    mul t1, a1, a1
    add t0, t0, t1
    bgt t0, a5, skip
    add t2, t4, a0
    add t3, t5, a1
    li t0, W
    mul t3, t3, t0
    add t3, t3, t2
    li t0, FB
    add t3, t3, t0
    sb a4, 0(t3)

skip:
    addi a0, a0, 1
    j circle_x

next_y_center:
    addi a1, a1, 1
    j circle_y

circle_done:
    lw a0, 0(sp)
    lw a1, 4(sp)
    lw a2, 8(sp)
    lw a3, 12(sp)
    lw t4, 16(sp)
    lw t5, 20(sp)
    addi sp, sp, 24
    ret