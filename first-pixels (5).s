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

li s0, 0x4000002C      # MustyV keyboard buffer
li s1, 4               # Current direction (starting right)
li s3, 4               # Previous direction (starting right)

#stop_cat is end screen/hitting wall (Change to end screen later)

# DRAW AND MOVEMENT
cat_right:
    call check_keyboard
    li t0, 4
    bne s1, t0, change_direction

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
    call check_keyboard
    li t0, 2
    bne s1, t0, change_direction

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
    call check_keyboard
    li t0, 3
    bne s1, t0, change_direction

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
    call check_keyboard
    li t0, 1
    bne s1, t0, change_direction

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

# KEYBOARD INPUT
# read the next keyboard input and update the direction in s1
check_keyboard:
    lw t1, 0(s0)
    beqz t1, keyboard_done

    li t2, 119          # w
    beq t1, t2, key_up

    li t2, 97           # a
    beq t1, t2, key_left

    li t2, 115          # s
    beq t1, t2, key_down

    li t2, 100          # d
    beq t1, t2, key_right

    j keyboard_done     # Ignore other keys

key_up:
    li s1, 1
    j keyboard_done

key_left:
    li s1, 2
    j keyboard_done

key_down:
    li s1, 3
    j keyboard_done

key_right:
    li s1, 4

keyboard_done:
    ret

change_direction:
    # since a 180degree change is even and a 90degree change is odd, this will 
    # call for a direction flip if the difference between two key inputs is odd
    xor t0, s1, s3
    andi t0, t0, 1
    beqz t0, direction_ready

    # erase the caterpillar before changing its dimensions
    li a4, 0
    call draw_func

    # swap width and height to flip caterpillar
    call flip_func

    # Keep the rotated rectangle inside the horizontal bound
    add t0, a0, a1
    li t1, 128
    ble t0, t1, check_bottom_after_flip
    sub a0, t1, a1

check_bottom_after_flip:
    # keep the rotated caterpillar inside the vertical bound
    add t0, a2, a3
    li t1, 96
    ble t0, t1, draw_after_flip
    sub a2, t1, a3

draw_after_flip:
    # draw and render the caterpillar in its new orientation
    li a4, 2
    call draw_func
    call show

direction_ready:
    mv s3, s1           # Remember the new direction

    li t0, 1
    beq s1, t0, cat_up

    li t0, 2
    beq s1, t0, cat_left

    li t0, 3
    beq s1, t0, cat_down

    j cat_right