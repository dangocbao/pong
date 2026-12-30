.data
	Red: .word 0xFF0000
	Blue: .word 0x0000FF
	Black: .word 0x000
	Magenta:    .word 0xFF00FF
	round:      .asciiz "Round: "
	message1st: .asciiz "score of 1st player: "
	message2nd: .asciiz "score of 2nd player: "
	buffer:     .asciiz " \n"
	endl:       .asciiz "------\n"

.eqv SCREEN_WIDTH     32
.eqv SCREEN_HEIGHT    32
.eqv MID_Y            12
.eqv MAX_X            31
.eqv MAX_Y            31
.eqv PADDLE_LENGTH    6
.eqv FRAMEBUFFER_BASE 0x10040000
.eqv KEYBOARD_CONTROL 0xFFFF0000
.eqv KEYBOARD_INPUT   0xFFFF0004
.eqv RESET_TIME       3000


.text
.globl main

main:

init:
	jal random
	li $s3, -1 # dx velocity
	li $s4, 1 # dy velocity
	li $s5, MID_Y # top yCord of 1st paddle
	li $s6, MID_Y # top yCord of 2nd paddle
	li $s0, 0 # initial score of 1st Player
	li $s7, 0 # initial score of 2nd Player

	jal init_left_paddle
	jal init_right_paddle
	jal print_score
	j loop

reset_init:
	jal random
	li $s3, -1 # dx velocity
	li $s4, 1 # dy velocity
	li $s5, MID_Y # top yCord of 1st paddle
	li $s6, MID_Y # top yCord of 2nd paddle

	jal init_left_paddle
	jal init_right_paddle
	j loop

reset_backdrop:
	li $t4, 0
	li $t5, 0

	addi $sp, $sp, -8
	sw $ra, 0($sp)

	j reset_backdrop_Y
	
reset_backdrop_Y:
	jal reset_backdrop_X
	addi $t5, $t5, 1
	li $t4, 0
	ble $t5, 31, reset_backdrop_Y		
	
	lw $ra, 0($sp)
	addi $sp, $sp, 8
	jr $ra

reset_backdrop_X:
	sw $ra, 4($sp)

loop_reset_backdrop_X:
	move $a1, $t4
	move $a2, $t5
	lw $a3, Black
	jal draw_dot
	addi $t4, $t4, 1
	ble $t4, MAX_X, loop_reset_backdrop_X

	lw $ra, 4($sp)
	jr $ra

reset:
	jal random
	jal reset_backdrop
	
	li $v0, 32
	li $a0, RESET_TIME
	syscall

	j reset_init

loop: 
	jal poll_keyboard
	move $t7, $v0

	beq $t7, 'w', call_left_paddle_up
	beq $t7, 's', call_left_paddle_down
	beq $t7, 'o', call_right_paddle_up
	beq $t7, 'l', call_right_paddle_down

	j continue

call_left_paddle_up:
	jal left_paddle_up
	j continue

call_left_paddle_down:
	jal left_paddle_down
	j continue

call_right_paddle_up:
	jal right_paddle_up
	j continue

call_right_paddle_down:
	jal right_paddle_down
	j continue

continue:
	add $t2, $s1, $s3 # nextX
	add $t3, $s2, $s4 # nextY

	bltz $t3, above_below
	bgt $t3, MAX_Y, above_below
	
	beqz $t2, check_left
	beq $t2, MAX_X, check_right
	
	j continue_2

check_left:
	bltz $s3, check_left_paddle_hit
	j continue_2

check_right:
	bgt $s3, $zero, check_right_paddle_hit
	j continue_2

check_left_paddle_hit:
	sge $t4, $t3, $s5
	addi $t6, $s5, PADDLE_LENGTH
	sle $t5, $t3, $t6
	and $t6, $t4, $t5
	beq $t6, 1, left_right
	j right_paddle_win

right_paddle_win:
	addi $s7, $s7, 1
	jal print_score

	j reset

check_right_paddle_hit:
	sge $t4, $t3, $s6
	addi $t6, $s6, 6
	sle $t5, $t3, $t6
	and $t6, $t4, $t5
	beq $t6, 1, left_right
	j left_paddle_win

left_paddle_win:
	addi $s0, $s0, 1
	jal print_score
	
	j reset

print_score:
	li $v0, 4
	la $a0, round
	syscall

	li $v0, 1
	add $a0, $s0, $s7
	syscall

	li $v0, 4
	la $a0, buffer
	syscall

	li $v0, 4
	la $a0, message1st
	syscall

	li $v0, 1
	move $a0, $s0
	syscall

	li $v0, 4
	la $a0, buffer
	syscall

	li $v0, 4
	la $a0, message2nd
	syscall

	li $v0, 1
	move $a0, $s7
	syscall

	li $v0, 4
	la $a0, buffer
	syscall

	li $v0, 4
	la $a0, endl
	syscall

	jr $ra

continue_2:
	lw $a3, Blue
	move $a1, $s1
	move $a2, $s2
	jal draw_dot

	li $v0, 32
	li $a0, 100
	syscall

	lw $a3, Black
	move $a1, $s1
	move $a2, $s2
	jal draw_dot

	move $s1, $t2
	move $s2, $t3

	j loop

left_right:
	neg $s3, $s3
	j continue_2

above_below:
	neg $s4, $s4
	j loop

exit: 
	li $v0, 10 
	syscall

poll_keyboard:
	lw $t0, KEYBOARD_CONTROL
	andi $t0, $t0, 1
	beqz $t0, no_key

	lw $v0, KEYBOARD_INPUT
	jr $ra

no_key: 
	li $v0, 0
	jr $ra

# calculate_address: Convert an coordinate (x, y) into memory address
# Input: $a1 - x coordindate
# Input: $a2 - y coordindate
# Return: $v0 - memory address if unit square

calculate_address:
	li $v0, FRAMEBUFFER_BASE

	sll $t0, $a1, 2
	sll $t1, $a2, 7
	add $v0, $v0, $t0
	add $v0, $v0, $t1
	
	jr $ra

# draw_dot: Draw a unit square with a color
# Input: $a1 - x coordinate
# Input: $a2 - y coordinate
# Input: $a3 - color

draw_dot:
	# $a3 color parameter
	bltz $a1, done_drawing # x < 0
	bltz $a2, done_drawing # y < 0
	bgt $a1, MAX_X, done_drawing
	bgt $a2, MAX_Y, done_drawing

	addi $sp, $sp, -4
	sw $ra, 0($sp) # store $ra of line 119 - caller of draw_dot
	jal calculate_address

	sw $a3, 0($v0)
	lw $ra, 0($sp)
	addi $sp, $sp, 4

done_drawing:
	jr $ra

# ############### Reset gamestate and Randomize ball's position ##########################

random:
	addi $sp, $sp, -16

	li $v0, 30
	syscall

	sw $a0, 0($sp) # store random number for seed
	li $v0, 40
	li $a0, 0
	lw $a1, 0($sp)
	syscall

	li $v0, 42
	li $a0, 0
	li $a1, 18
	syscall
	blt $a0, 6, adjust_random_X_plus
	bgt $a0, 25, adjust_random_X_minus

random_continue_Y:
	sw $a0, 4($sp) # store random X coordinate for ball

	li $v0, 42
	li $a0, 0
	li $a1, MAX_X # excluded upper bound
	syscall
	blt $a0, 6, adjust_random_Y_plus
	bgt $a0, 25, adjust_random_Y_minus

random_continue_store:
	sw $a0, 8($sp) # store random Y coordinate for ball

	lw $s1, 4($sp)
	lw $s2, 8($sp)

	addi $sp, $sp, 12
	jr $ra

adjust_random_X_plus:
	addi $a0, $a0, 6
	j random_continue_Y

adjust_random_X_minus:
	addi $a0, $a0, -6
	j random_continue_Y

adjust_random_Y_plus:
	addi $a0, $a0, 6
	j random_continue_store

adjust_random_Y_minus:
	addi $a0, $a0, -6
	j random_continue_store
	
# ############### Draw 1st Paddle ##########################
init_left_paddle:
	addi $sp, $sp, -16
	sw $ra, 12($sp) # store $ra of call_initPaddles to line 33

	li $a1, 0
	addi $t0, $s5, 6
	sw $s5, 0($sp)
	sw $t0, 4($sp)
	lw $a3, Red
	jal loop_left_paddle_up

left_paddle_up: 
	addi $sp, $sp, -16
	sw $ra, 12($sp)

	blez $s5, loop_left_paddle_up_done
	
	li $a1, 0
	addi $a2, $s5, 6
	lw $a3, Black
	jal draw_dot

	addi $s5, $s5, -1
	sw $s5, 0($sp)
	addi $t0, $s5, 6
	move $t4, $s5
	sw $t0, 4($sp)
	lw $a3, Red

loop_left_paddle_up:
	lw $t4, 0($sp)
	move $a2, $t4
	jal draw_dot

	addi $t4, $t4, 1
	sw $t4, 0($sp)

	lw $t0, 4($sp)
	ble $t4, $t0, loop_left_paddle_up

loop_left_paddle_up_done:
	lw   $ra, 12($sp)
	addi $sp, $sp, 16
	jr   $ra

left_paddle_down:
	addi $sp, $sp, -16
	sw $ra, 12($sp)
	
	bge $s5, 25, loop_left_paddle_down_done # $s5 + 6 >= 32 break

	li $a1, 0
	move $a2, $s5
	lw $a3, Black
	jal draw_dot

	addi $s5, $s5, 1
	sw $s5, 0($sp)    
	addi $t0, $s5, 6 
	sw $t0, 4($sp)   
	lw $a3, Red

loop_left_paddle_down:
	lw $t4, 0($sp)
	move $a2, $t4
	jal draw_dot

	addi $t4, $t4, 1
	sw $t4, 0($sp)

	lw $t0, 4($sp)
	ble $t4, $t0, loop_left_paddle_down

loop_left_paddle_down_done:
	lw   $ra, 12($sp)
	addi $sp, $sp, 16
	jr   $ra

# ############### Draw 2nd Paddle ##########################

init_right_paddle:
	addi $sp, $sp, -16
	sw $ra, 12($sp)

	li $a1, MAX_X
	lw $a3, Red
	addi $t0, $s6, 6
	sw $s6, 0($sp)
	sw $t0, 4($sp)
	jal loop_right_paddle_up

right_paddle_up: 
	addi $sp, $sp, -16
	sw $ra, 12($sp)

	blez $s6, loop_right_paddle_up_done
	
	li $a1, MAX_X
	addi $a2, $s6, PADDLE_LENGTH
	lw $a3, Black
	jal draw_dot

	addi $s6, $s6, -1
	sw $s6, 0($sp)
	addi $t0, $s6, PADDLE_LENGTH # upper bound
	sw $t0, 4($sp)
	lw $a3, Red

loop_right_paddle_up:
	lw $t5, 0($sp)
	move $a2, $t5
	jal draw_dot

	addi $t5, $t5, 1
	sw $t5, 0($sp)

	lw $t0, 4($sp)
	ble $t5, $t0, loop_right_paddle_up

loop_right_paddle_up_done:
	lw   $ra, 12($sp)
	addi $sp, $sp, 16
	jr   $ra

right_paddle_down:
	addi $sp, $sp, -16
	sw $ra, 12($sp)
	
	bge $s6, 25, loop_right_paddle_down_done # $s5 + 6 >= 32 break

	li $a1, MAX_X
	move $a2, $s6
	lw $a3, Black
	jal draw_dot

	addi $s6, $s6, 1
	sw $s6, 0($sp)    
	addi $t0, $s6, PADDLE_LENGTH
	sw $t0, 4($sp)   
	lw $a3, Red

loop_right_paddle_down:
	lw $t5, 0($sp)
	move $a2, $t5
	jal draw_dot

	addi $t5, $t5, 1
	sw $t5, 0($sp)

	lw $t0, 4($sp)
	ble $t5, $t0, loop_right_paddle_down

loop_right_paddle_down_done:
	lw   $ra, 12($sp)
	addi $sp, $sp, 16
	jr   $ra

