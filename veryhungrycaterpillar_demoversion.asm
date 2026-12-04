# The Very Hungry Caterpillar: Byte by Byte
# CPE 2300 Final Group Project
# Diana Aguirre, Nina Agosthazi, & Sophia Keirns
#
# Controls:
#	W = Up
#	A = Left
#	S = Down
#	D = Right
#
# Direction:
#	0 = Up
#	1 = Right
#	2 = Down
#	3 = Left


# -- GLOBAL CONSTANTS AND VARIABLES --
.eqv FB		0x10010000
.eqv W		128
.eqv CELL	6
.eqv MAX_BODY	300

.data
framebuffer: .space 65536

# ~ Food and Collision variables ~
food_x: .word 5 	#store food's X position
food_y: .word 3 	#store food's y position

score: .word 0  	#score starts @ 0 

level: .word 1  	#game starts at level 1
grow_pending: .word 0	#signal for caterpillar to grow

GRID_WIDTH: .word 20	#temp  width
GRID_HEIGHT:.word 15	#temp  height

# ~ Player movement variables ~
player_x: .word 3
player_y: .word 3

direction: .word 1

# Potential next position
next_x: .word 0
next_y: .word 0

# Caterpillar body starting length
body_length: .word 3

# Head of the Caterpillar represented by Index 0
body_x: .word 3, 2, 1
	.space 1188
	
body_y: .word 3, 3, 3
	.space 1188

.text
.globl main

# -- MAIN GAME LOOP --
main:
	li s0, 0xFFFF0000	# Load base MMIO address
	
	jal ra, color		# Initialize color palette
	
	jal ra, draw_game	# Draw initial game
	
	li a0, 500		# Give player time to see their starting position
	li a7, 32
	ecall
	
game_loop:
	jal ra, read_input		# Read keyboard input
	
	jal ra, calculate_next_position	# Calculate the head's next position
	
	# Check whether the next position would be drawn outside the board
	la t0, next_x
	lw a0, 0(t0)
	
	la t0, next_y
	lw a1, 0(t0)
	
	bltz a0, game_over
	bltz a1, game_over
	
	la t0, GRID_WIDTH
	lw t1, 0(t0)
	
	bge a0, t1, game_over
	
	la t0, GRID_HEIGHT
	lw t1, 0(t0)
	bge a1, t1, game_over
	
	la t0, food_x
	lw a2, 0(t0)
	
	la t0, food_y
	lw a3, 0(t0)
	
	jal ra, check_food_collision
	beqz a0, update_game
	jal ra, handle_food_eaten

update_game:
	# Move caterpillar without growing
	jal ra, erase_body
	jal ra, update_body
	jal ra, draw_game
	jal ra, game_delay
	j game_loop
	
game_over:
	li a7, 10
	ecall
	
# -- PLAYER MOVEMENT -- (Nina Agosthazi)
# Reads keyboard input, determines movement direction, calculates the next position,
# updates the caterpillar's body, and controls the movement speed.

# ~ Read Keyboard Input ~
read_input:
	# Check receiver control register
	lw t0, 0(s0)
	andi t0, t0, 1
	beqz t0, input_done
	
	# Read receiver data register
	lw t1, 4(s0)
	andi t1, t1, 0xFF
	
	# Load current direction
	la t3, direction
	lw t4, 0(t3)
	
	# Compare against WASD ASCII codes
	li t2, 119		# 'w'
	beq t1, t2, move_up
	
	li t2, 97		# 'a'
	beq t1, t2, move_left
	
	li t2, 115		# 's'
	beq t1, t2, move_down
	
	li t2, 100		# 'd'
	beq t1, t2, move_right
	
	j input_done		# Ignore other keys
	
move_up:
	# Prevent reversing from down to up
	li t2, 2
	beq t4, t2, input_done
	
	li t2, 0
	sw t2, 0(t3)
	
	j input_done
	
move_left:
	# Prevent reversing from right to left
	li t2, 1
	beq t4, t2, input_done
	
	li t2, 3
	sw t2, 0(t3)
	
	j input_done
	
move_down:
	# Prevent reversing from up to down
	li t2, 0
	beq t4, t2, input_done
	
	li t2, 2
	sw t2, 0(t3)
	
	j input_done
	
move_right:
	# Prevent reversing from left to right
	li t2, 3
	beq t4, t2, input_done
	
	li t2, 1
	sw t2, 0(t3)
	
input_done:
	ret

# ~ Calculate Next Position ~
calculate_next_position:
	la t0, player_x
	lw t1, 0(t0)
	
	la t0, player_y
	lw t2, 0(t0)
	
	la t0, direction
	lw t3, 0(t0)
	
	beqz t3, next_up
	
	li t4, 1
	beq t3, t4, next_right
	
	li t4, 2
	beq t3, t4, next_down
	
	li t4, 3
	beq t3, t4, next_left
	
	j save_next_position
	
next_up:
	addi t2, t2, -1
	j save_next_position
	
next_right: 
	addi t1, t1, 1
	j save_next_position
	
next_down:
	addi t2, t2, 1
	j save_next_position
	
next_left:
	addi t1, t1, -1
	
save_next_position:
	la t0, next_x
	sw t1, 0(t0)
	
	la t0, next_y
	sw t2, 0(t0)
	
	ret
	
# ~ Update Caterpillar Body ~
update_body:
	la t0, body_length
	lw t1, 0(t0)
	
	# Check whether the caterpillar needs to grow
	la t2, grow_pending
	lw t3, 0(t2)
	
	beqz t3, shift_body
	
	# Prevent exceeding allocated body memory
	li t4, MAX_BODY
	bge t1, t4, clear_growth
	
	# Increase body length
	addi t1, t1, 1
	sw t1, 0(t0)
	
clear_growth:
	# Reset growth signal
	sw zero, 0(t2)
	
shift_body:
	# Start at the last body segment
	addi t1, t1, -1
	
	la t2, body_x
	la t3, body_y
	
shift_loop:
	# Stop when head is reached
	blez t1, set_new_head
	
	# Current segment offset
	slli t4, t1, 2
	
	# Previous segment offset
	addi t5, t4, -4
	
	# Copy previous x into current x
	add t6, t2, t5
	lw a0, 0(t6)
	
	add t6, t2, t4
	sw a0, 0(t6)
	
	# Copy previous y into current y
	add t6, t3, t5
	lw a0, 0(t6)
	
	add t6, t3, t4
	sw a0, 0(t6)
	
	# Move to previous segment
	addi t1, t1, -1
	
	j shift_loop
	
set_new_head:
	# Load new head x coordinate
	la t0, next_x
	lw t1, 0(t0)
	
	# Update body_x[0]
	sw t1, 0(t2)
	
	# Update player_x
	la t0, player_x
	sw t1, 0(t0)
	
	# Load new head y coordinate
	la t0, next_y
	lw t1, 0(t0)
	
	# Update body_y[0]
	sw t1, 0(t3)
	
	# Update player_y
	la t0, player_y
	sw t1, 0(t0)
	
	ret

# ~ Game Delay ~
game_delay: 
	# Base delay: 250 milliseconds
	li a0, 250
	
	# Increase speed as level increases
	la t0, level
	lw t1, 0(t0)
	
	addi t1, t1, -1
	li t2, 20
	mul t1, t1, t2
	
	sub a0, a0, t1
	
	# Minimum delay of 80 milliseconds
	li t2, 80
	bge a0, t2, sleep_game
	
	mv a0, t2
	
sleep_game:
	li a7, 32
	ecall
	
	ret
	
# -- COLLISIONS, FOOD, AND SCORE -- (Diana Aguirre)

#checks caterpillar head touches food
check_food_collision:
	bne a0,a2,no_collision      	  #if head x != x, jump to no_collision 
	bne a1,a3,no_collision     	  #if heay y !=y, jump to no_collision
	
	li a0,1                     	  #both match , return 1 
	ret                         	  #return to function call
	
no_collision:
	li a0, 0                   	  #return 0 (no collision) 
	ret                       	  #return
	
update_score:
	la t0, score 			  # load address of score
	lw t1, 0(t0) 			  # load current score
	addi t1,t1,1 			  #increase score by 1
	sw t1,0(t0)			  #save updated score 
	
	li a0, 0 
	ret
	
check_progression:
	la t0,score 			  #get address of score 
	lw t1, 0(t0)			  #load current score 
	
	la t3, level 			  #get address of level
	lw t4,0(t3) 			  #load current level
	
	li t2,5 			  #each level requires 5 pts
	mul t2,t4,t2 			  #find next level limit
	
	blt t1,t2,progression_done        #if score less 5, skip 
	
    		addi t4, t4, 1           	  # Increase level
    		sw t4, 0(t3)             	  # Save new level
    	
progression_done:
	ret 				  # return to caller
	
	
place_new_food:
    	li a7, 42              # Select random integer 

    	li a0, 0               # Random number generator ID
    	li a1, 20              # Upper bound for X (temporary)
    	ecall                  # Generate random X
    	mv t0, a0              # Save random X

    	li a7, 42              # Select random integer  again
    	li a0, 0               # Random number generator ID
    	li a1, 15              # Upper bound for Y (temporary)
    	ecall                  # Generate random Y
    	mv t1, a0              # Save random Y

    	la t2, food_x          # Get address of food X
    	sw t0, 0(t2)           # Store new X coordinate

    	la t2, food_y          # Get address of food Y
    	sw t1, 0(t2)           # Store new Y coordinate

    	ret                    

handle_food_eaten:
	addi sp, sp, -4 	   # make room on the stack
	sw ra, 0(sp) 		   # save return address  

    		jal ra, update_score       # Increase score
    		jal ra, check_progression  # Check for level changes
    		jal ra, place_new_food     # Generate another food item
    	
    		la t0, grow_pending 	   # get address of growth signal
    		li t1, 1		   # set growth signal to 1
    		sw t1, 0(t0)		   # tell movement code to grow
    		
    		lw ra, 0(sp) 		   # restore return address
    		addi sp, sp, 4 		   # restore stack 
    		ret
    	
# -- DRAWING (Sophia Keirns) --
# Original rectangle and circle algorithms, adapted to RARS RGB words.

draw_func:
    mv t1, a2          #starting y
    add t3, t1, a3     #end y

y_check:
    beq t1, t3, end
    mv t0, a0          #starting x
    add t2, t0, a1     #end x

convert:
    beq t0, t2, next_draw_y
    li t5, W
    mul t6, t1, t5        
    add t6, t6, t0     #convert to domain position
    slli t6, t6, 2
    li t4, FB
    add t6, t6, t4     #add color offset
    sw a4, 0(t6)       #load color in chosen pixel
    addi t0, t0, 1
    j convert

next_draw_y:
    addi t1, t1, 1
    j y_check

end:
    ret


fruit_func:
    mv   t4, a0          # center x
    mv   t5, a1          # center y
    mv   t6, a2          # radius
    mv   a4, a3          # color
    mul  a5, t6, t6      # radius squared
    sub  a1, zero, t6    #-radius

circle_y:
    bgt  a1, t6, circle_done
    sub  a0, zero, t6    #-radius

circle_x:
    bgt  a0, t6, next_y_center  
    mul  t0, a0, a0      
    mul  t1, a1, a1
    add  t0, t0, t1
    bgt  t0, a5, skip
    add  t2, t4, a0
    add  t3, t5, a1
    li   t0, W
    mul  t3, t3, t0
    add  t3, t3, t2
    slli t3, t3, 2
    li   t0, FB
    add  t3, t3, t0
    sw   a4, 0(t3)

skip:
    addi a0, a0, 1
    j circle_x

next_y_center:
    addi a1, a1, 1
    j circle_y

circle_done:
    ret


# Initialize black background once.
color:
    li a0, 0
    li a1, 128
    li a2, 0
    li a3, 128
    li a4, 0
    j draw_func


# Erase old segments before changing their coordinates.
erase_body:
    li a3, 0
    j render_body


draw_game:
    addi sp, sp, -16
    sw ra, 0(sp)

    la t0, food_x
    lw a0, 0(t0)
    la t0, food_y
    lw a1, 0(t0)

    li t0, CELL
    mul a0, a0, t0
    mul a1, a1, t0

    addi a0, a0, 3
    addi a1, a1, 3

    li a2, 2
    li a3, 0xFFA500
    jal ra, fruit_func

    li a3, 0x449D44
    jal ra, render_body

    lw ra, 0(sp)
    addi sp, sp, 16
    ret


# Draw or erase each body segment using the original circle function.
render_body:
    addi sp, sp, -16
    sw ra, 0(sp)
    sw s1, 4(sp)
    sw s2, 8(sp)

    mv s2, a3
    la t0, body_length
    lw s1, 0(t0)

body_draw_loop:
    addi s1, s1, -1
    bltz s1, body_draw_done

    slli t0, s1, 2

    la t1, body_x
    add t1, t1, t0
    lw a0, 0(t1)

    la t1, body_y
    add t1, t1, t0
    lw a1, 0(t1)

    li t0, CELL
    mul a0, a0, t0
    mul a1, a1, t0

    addi a0, a0, 3
    addi a1, a1, 3

    li a2, 2
    mv a3, s2
    jal ra, fruit_func

    j body_draw_loop

body_draw_done:
    lw ra, 0(sp)
    lw s1, 4(sp)
    lw s2, 8(sp)
    addi sp, sp, 16
    ret
