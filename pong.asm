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

.text
.globl main

main:

init:
	jal random
	li $s3, -1 # dx velocity
	li $s4, 1 # dy velocity
	li $s5, 12 # top yCord of 1st paddle
	li $s6, 12 # top yCord of 2nd paddle
	li $s0, 0 # initial score of 1st Player
	li $s7, 0 # initial score of 2nd Player

	jal init1stPaddle
	jal init2ndPaddle
	jal print_score
	j loop

reset_init:
	jal random
	li $s3, -1 # dx velocity
	li $s4, 1 # dy velocity
	li $s5, 12 # top yCord of 1st paddle
	li $s6, 12 # top yCord of 2nd paddle

	jal init1stPaddle
	jal init2ndPaddle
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

reset_backdrop_X_loop:
	move $a1, $t4
	move $a2, $t5
	lw $a3, Black
	jal DrawDot
	addi $t4, $t4, 1
	ble $t4, 31, reset_backdrop_X_loop

	lw $ra, 4($sp)
	jr $ra

reset:
	jal random
	jal reset_backdrop
	
	li $v0, 32
	li $a0, 3000
	syscall

	j reset_init

loop: 
	jal PollKeyboard
	move $t7, $v0

	beq $t7, 'w', call_up1stPaddle
	beq $t7, 's', call_down1stPaddle
	beq $t7, 'o', call_up2ndPaddle
	beq $t7, 'l', call_down2ndPaddle

	j continue

call_up1stPaddle:
	jal up1stPaddle
	j continue

call_down1stPaddle:
	jal down1stPaddle
	j continue

call_up2ndPaddle:
	jal up2ndPaddle
	j continue

call_down2ndPaddle:
	jal down2ndPaddle
	j continue

continue:
	add $t2, $s1, $s3 # nextX
	add $t3, $s2, $s4 # nextY

	bltz $t3, above_below
	bgt $t3, 31, above_below
	
	beqz $t2, checkLeft
	beq $t2, 31, checkRight
	
	j continue_2

checkLeft:
	bltz $s3, checkHit1stPaddle
	j continue_2

checkRight:
	bgt $s3, $zero, checkHit2ndPaddle
	j continue_2

checkHit1stPaddle:
	sge $t4, $t3, $s5
	addi $t6, $s5, 6
	sle $t5, $t3, $t6
	and $t6, $t4, $t5
	beq $t6, 1, left_right
	j win_2ndPaddle

win_2ndPaddle:
	addi $s7, $s7, 1
	jal print_score

	li $v0, 32
	li $a0, 1000

	j reset

checkHit2ndPaddle:
	sge $t4, $t3, $s6
	addi $t6, $s6, 6
	sle $t5, $t3, $t6
	and $t6, $t4, $t5
	beq $t6, 1, left_right
	j win_1stPaddle

win_1stPaddle:
	addi $s0, $s0, 1
	jal print_score
	
	li $v0, 32
	li $a0, 1000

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
	jal DrawDot

	li $v0, 32
	li $a0, 100
	syscall

	lw $a3, Black
	move $a1, $s1
	move $a2, $s2
	jal DrawDot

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

PollKeyboard:
	lw $t0, 0xFFFF0000
	andi $t0, $t0, 1
	beqz $t0, noKey

	lw $v0, 0xFFFF0004
	jr $ra

noKey: 
	li $v0, 0
	jr $ra

# CalculateAddress: Convert an coordinate (x, y) into memory address
# Input: $a1 - x coordindate
# Input: $a2 - y coordindate
# Return: $v0 - memory address if unit square

CalculateAddress:
	li $v0, 0x10040000

	sll $t0, $a1, 2
	sll $t1, $a2, 7
	add $v0, $v0, $t0
	add $v0, $v0, $t1
	
	jr $ra

# DrawDot: Draw a unit square with a color
# Input: $a1 - x coordinate
# Input: $a2 - y coordinate
# Input: $a3 - color

DrawDot:
	# $a3 color parameter
	bltz $a1, doneDrawing # x < 0
	bltz $a2, doneDrawing # y < 0
	bgt $a1, 31, doneDrawing
	bgt $a2, 31, doneDrawing

	addi $sp, $sp, -4
	sw $ra, 0($sp) # store $ra of line 119 - caller of DrawDot
	jal CalculateAddress

	sw $a3, 0($v0)
	lw $ra, 0($sp)
	addi $sp, $sp, 4

doneDrawing:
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
	li $a1, 31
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
init1stPaddle:
	addi $sp, $sp, -16
	sw $ra, 12($sp) # store $ra of call_initPaddles to line 33

	li $a1, 0
	addi $t0, $s5, 6
	sw $s5, 0($sp)
	sw $t0, 4($sp)
	lw $a3, Red
	jal loopUp1stPaddle

up1stPaddle: 
	addi $sp, $sp, -16
	sw $ra, 12($sp)

	blez $s5, up1stPaddle_done
	
	li $a1, 0
	addi $a2, $s5, 6
	lw $a3, Black
	jal DrawDot

	addi $s5, $s5, -1
	sw $s5, 0($sp)
	addi $t0, $s5, 6
	move $t4, $s5
	sw $t0, 4($sp)
	lw $a3, Red

loopUp1stPaddle:
	lw $t4, 0($sp)
	move $a2, $t4
	jal DrawDot

	addi $t4, $t4, 1
	sw $t4, 0($sp)

	lw $t0, 4($sp)
	ble $t4, $t0, loopUp1stPaddle

up1stPaddle_done:
	lw   $ra, 12($sp)
	addi $sp, $sp, 16
	jr   $ra

down1stPaddle:
	addi $sp, $sp, -16
	sw $ra, 12($sp)
	
	bge $s5, 25, down1stPaddle_done # $s5 + 6 >= 32 break

	li $a1, 0
	move $a2, $s5
	lw $a3, Black
	jal DrawDot

	addi $s5, $s5, 1
	sw $s5, 0($sp)    
	addi $t0, $s5, 6 
	sw $t0, 4($sp)   
	lw $a3, Red

loopDown1stPaddle:
	lw $t4, 0($sp)
	move $a2, $t4
	jal DrawDot

	addi $t4, $t4, 1
	sw $t4, 0($sp)

	lw $t0, 4($sp)
	ble $t4, $t0, loopDown1stPaddle

down1stPaddle_done:
	lw   $ra, 12($sp)
	addi $sp, $sp, 16
	jr   $ra

# ############### Draw 2nd Paddle ##########################

init2ndPaddle:
	addi $sp, $sp, -16
	sw $ra, 12($sp)

	li $a1, 31
	lw $a3, Red
	addi $t0, $s6, 6
	sw $s6, 0($sp)
	sw $t0, 4($sp)
	jal loopUp2ndPaddle

up2ndPaddle: 
	addi $sp, $sp, -16
	sw $ra, 12($sp)

	blez $s6, up2ndPaddle_done
	
	li $a1, 31
	addi $a2, $s6, 6
	lw $a3, Black
	jal DrawDot

	addi $s6, $s6, -1
	sw $s6, 0($sp)
	addi $t0, $s6, 6 # upper bound
	sw $t0, 4($sp)
	lw $a3, Red

loopUp2ndPaddle:
	lw $t5, 0($sp)
	move $a2, $t5
	jal DrawDot

	addi $t5, $t5, 1
	sw $t5, 0($sp)

	lw $t0, 4($sp)
	ble $t5, $t0, loopUp2ndPaddle

up2ndPaddle_done:
	lw   $ra, 12($sp)
	addi $sp, $sp, 16
	jr   $ra

down2ndPaddle:
	addi $sp, $sp, -16
	sw $ra, 12($sp)
	
	bge $s6, 25, down2ndPaddle_done # $s5 + 6 >= 32 break

	li $a1, 31
	move $a2, $s6
	lw $a3, Black
	jal DrawDot

	addi $s6, $s6, 1
	sw $s6, 0($sp)    
	addi $t0, $s6, 6 
	sw $t0, 4($sp)   
	lw $a3, Red

loopDown2ndPaddle:
	lw $t5, 0($sp)
	move $a2, $t5
	jal DrawDot

	addi $t5, $t5, 1
	sw $t5, 0($sp)

	lw $t0, 4($sp)
	ble $t5, $t0, loopDown2ndPaddle

down2ndPaddle_done:
	lw   $ra, 12($sp)
	addi $sp, $sp, 16
	jr   $ra

