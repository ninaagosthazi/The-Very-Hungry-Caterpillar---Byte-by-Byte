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
call init_food         # NEW: set score to 0 and place first food

#stop_cat is end screen/hitting wall (Change to end screen later)

# DRAW AND MOVEMENT
cat_right:
    call check_keyboard
    call check_food        # NEW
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
    call check_food        # NEW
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
    call check_food        # NEW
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
    call check_food        # NEW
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

# =====================================================
# FOOD AND SCORE
# s4 = food eaten(collisions), s5 = random number, s6 = food x, s7 = food y

init_food:                  #runs once at the startto set food and score 
    addi sp, sp, -4        #runs in all 4 movement loops so game keeps checking for collisions
    sw ra, 0(sp)
    li s4, 0               # score
    li s5, 0x1234ABCD      # random seed (any number except 0)
    call spawn_food
    call draw_food
    call draw_score
    lw ra, 0(sp)
    addi sp, sp, 4
    ret

# runs every frame: eat food if touching, then redraw food and score
check_food:                 #
    addi sp, sp, -4
    sw ra, 0(sp)
    call random            # keeps changing, so food spots depend on how you play
    call check_collision
    beqz t0, food_redraw

    addi s4, s4, 1         # count the food

    addi sp, sp, -20       # save the caterpillar
    sw a0, 0(sp)
    sw a1, 4(sp)
    sw a2, 8(sp)
    sw a3, 12(sp)
    sw a4, 16(sp)

    mv a0, s6              # erase eaten food
    li a1, 4
    mv a2, s7
    li a3, 4
    li a4, 0
    call draw_func

    li a0, 1               # erase old score
    li a1, 7
    li a2, 1
    li a3, 5
    call draw_func

    lw a0, 0(sp)           # restore the caterpillar
    lw a1, 4(sp)
    lw a2, 8(sp)
    lw a3, 12(sp)
    lw a4, 16(sp)
    addi sp, sp, 20
    call draw_func         # repaint it over the erased spots
    call spawn_food

food_redraw:
    call draw_food
    call draw_score
    lw ra, 0(sp)
    addi sp, sp, 4
    ret

# xorshift random number generator
random:                         #makes a new pseudo-random number using shifts and xor
    slli t0, s5, 13
    xor s5, s5, t0
    srli t0, s5, 17
    xor s5, s5, t0
    slli t0, s5, 5
    xor s5, s5, t0
    ret

# pick a new food spot, not on the score or the caterpillar
spawn_food:
    addi sp, sp, -4
    sw ra, 0(sp)
spawn_retry:
    call random
    li t1, 125
    remu s6, s5, t1        # x = 0..124
    call random
    li t1, 93
    remu s7, s5, t1        # y = 0..92
    li t1, 10
    bge s6, t1, spawn_check
    li t1, 8
    blt s7, t1, spawn_retry
spawn_check:
    call check_collision
    bnez t0, spawn_retry
    lw ra, 0(sp)
    addi sp, sp, 4
    ret

# COLLISION: returns t0 = 1 if the caterpillar overlaps the 4x4 food, else 0
check_collision:
    li t0, 0
    add t1, a0, a1
    bge s6, t1, touch_done
    addi t1, s6, 4
    bge a0, t1, touch_done
    add t1, a2, a3
    bge s7, t1, touch_done
    addi t1, s7, 4
    bge a2, t1, touch_done
    li t0, 1
touch_done:
    ret

draw_food:
    addi sp, sp, -24
    sw ra, 0(sp)
    sw a0, 4(sp)
    sw a1, 8(sp)
    sw a2, 12(sp)
    sw a3, 16(sp)
    sw a4, 20(sp)
    mv a0, s6
    li a1, 4
    mv a2, s7
    li a3, 4
    li a4, 3               # orange
    call draw_func
    lw ra, 0(sp)
    lw a0, 4(sp)
    lw a1, 8(sp)
    lw a2, 12(sp)
    lw a3, 16(sp)
    lw a4, 20(sp)
    addi sp, sp, 24
    ret

# show the score (00-99) in the top left corner
draw_score:
    addi sp, sp, -4
    sw ra, 0(sp)
    li t0, 100
    remu t1, s4, t0
    li t0, 10
    divu a6, t1, t0        # tens digit
    li a7, 1
    call draw_digit
    li t0, 10
    remu a6, s4, t0        # ones digit
    li a7, 5
    call draw_digit
    lw ra, 0(sp)
    addi sp, sp, 4
    ret

# a6 = digit, a7 = x position. Each digit is a 3x5 picture stored in 15 bits
draw_digit:
    li t0, 0x7B6F          # 0
    li t1, 0
    beq a6, t1, digit_go
    li t0, 0x2C97          # 1
    li t1, 1
    beq a6, t1, digit_go
    li t0, 0x73E7          # 2
    li t1, 2
    beq a6, t1, digit_go
    li t0, 0x73CF          # 3
    li t1, 3
    beq a6, t1, digit_go
    li t0, 0x5BC9          # 4
    li t1, 4
    beq a6, t1, digit_go
    li t0, 0x79CF          # 5
    li t1, 5
    beq a6, t1, digit_go
    li t0, 0x79EF          # 6
    li t1, 6
    beq a6, t1, digit_go
    li t0, 0x7249          # 7
    li t1, 7
    beq a6, t1, digit_go
    li t0, 0x7BEF          # 8
    li t1, 8
    beq a6, t1, digit_go
    li t0, 0x7BCF          # 9
    li t1, 9
    beq a6, t1, digit_go
digit_go:
    li t2, 14              # current bit
    li t3, 1               # y
digit_row:
    li t4, 0               # column
digit_col:
    srl t5, t0, t2
    andi t5, t5, 1
    beqz t5, digit_skip
    li t6, W
    mul t6, t3, t6
    add t6, t6, t4
    add t6, t6, a7
    li t5, FB
    add t6, t6, t5
    li t5, 1               # light green
    sb t5, 0(t6)
digit_skip:
    addi t2, t2, -1
    addi t4, t4, 1
    li t5, 3
    blt t4, t5, digit_col
    addi t3, t3, 1
    li t5, 6
    blt t3, t5, digit_row
    ret