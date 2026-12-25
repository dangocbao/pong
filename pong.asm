.data
	Red: .word 0xFF0000
	Blue: .word 0x0000FF
	Black: .word 0x000

.text

.globl main

main:
	li $s1, 1 # x position
	li $s2, 3 # y position
	li $s3, 1 # dx velocity
	li $s4, 1 # dy velocity
	li $s5, 12 # yCord of 1st paddle
	li $s6, 12 # yCord of 2nds paddle

loop: 
	li $t8, 'w'
	li $t9, 's'
	jal PollKeyboard
	beq $v0, $t8, call_up1stPaddle
	beq $v0, $t9, call_down1stPaddle
	j continue

call_up1stPaddle:
	jal up1stPaddle
	j continue

call_down1stPaddle:
	jal down1stPaddle
	j continue

continue:
	
	add $t2, $s1, $s3 # nextX
	add $t3, $s2, $s4 # nextY

	bgt $t2, 31, left_right
	bltz $t2, left_right

	bgt $t3, 31, above_below
	bltz $t3, above_below

	lw $a3, Blue
	move $a1, $s1
	move $a2, $s2
	jal DrawDot

	li $v0, 32
	li $a0, 16
	syscall

	lw $a3, Black
	move $a1, $s1
	move $a2, $s2
	jal DrawDot

	add $s1, $s1, $s3
	andi $s1, 31
	add $s2, $s2, $s4
	andi $s2, 31

	move $t2, $s1
	move $t3, $s2
	
	# jal Draw2ndPaddle

	move $s1, $t2
	move $s2, $t3
	lw $a3, Black

	j loop

li $v0, 10 
syscall

left_right:
	neg $s3, $s3

	j loop

above_below:
	neg $s4, $s4
	
	j loop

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

	addi $sp, $sp, -8
	sw $ra, 4($sp) # store $ra of line 119 - caller of DrawDot
	jal CalculateAddress

	sw $a3, 0($v0)
	lw $ra, 4($sp)
	addi $sp, $sp, 8

doneDrawing:
	jr $ra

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
	sw $t0, 4($sp)
	lw $a3, Red

loopUp1stPaddle:
	lw $t4, 0($sp)
	move $a2, $t4
	jal DrawDot

	lw $t4, 0($sp)
	addi $t4, $t4, 1
	sw $t4, 0($sp)

	lw $t4, 0($sp)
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

	lw $t4, 0($sp)
	addi $t4, $t4, 1
	sw $t4, 0($sp)

	lw $t4, 0($sp)
	lw $t0, 4($sp)
	ble $t4, $t0, loopDown1stPaddle

down1stPaddle_done:
	lw   $ra, 12($sp)
	addi $sp, $sp, 16
	jr   $ra

Draw2ndPaddle:
	addi $sp, $sp, -4
	sw $ra, 0($sp)

	li $s6, 12 # yCord of 2nd paddle

	lw $s0, Red
	li $a1, 31
	li $t5, 18

loop2ndPaddle:
	addi $s6, $s6, 1
	move $a2, $s6
	jal DrawDot
	bgt $t5, $s6, loop2ndPaddle

endDrawPaddle:
	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra