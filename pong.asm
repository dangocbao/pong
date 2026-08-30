.data
	Red: .word 0xFF0000
	Blue: .word 0x0000FF
	Black: .word 0x000

.text

.globl main

main:
	li $a0, 1 # x position
	li $a1, 3 # y position
	li $a2, 1 # dx velocity
	li $a3, 1 # dy velocity
	
	left_right:
		neg $a2, $a2
		
		j loop

	above_below:
		neg $a3, $a3
		
		j loop

	loop: 
		add $t2, $a0, $a2 # nextX
		add $t3, $a1, $a3 # nextY

		bgt $t2, 31, left_right
		bltz $t2, left_right

		bgt $t3, 31, above_below
		bltz $t3, above_below

		lw $s0, Red
		jal DrawDot

		addi $sp, $sp, -4 
		sw $a0, 0($sp)

		li $v0, 32
		li $a0, 16
		syscall

		lw $a0, 0($sp)
		addi $sp, $sp, 4

		lw $s0, Black
		jal DrawDot

		add $a0, $a0, $a2
		andi $a0, 31
		add $a1, $a1, $a3
		andi $a1, 31

		move $t2, $a0
		move $t3, $a1
		lw $s0, Red
		
		jal Draw1stPaddle
		jal Draw2ndPaddle

		move $a0, $t2
		move $a1, $t3
		lw $s0, Black

		j loop

	li $v0, 10 
	syscall

# CalculateAddress: Convert an coordinate (x, y) into memory address
# Input: $a0 - x coordindate
# Input: $a1 - y coordindate
# Return: $v0 - memory address if unit square
CalculateAddress:
	li $v0, 0x10040000

	sll $t0, $a0, 2
	sll $t1, $a1, 7
	add $v0, $v0, $t0
	add $v0, $v0, $t1
	
	jr $ra

# DrawDot: Draw a unit square with a color
# Input: $a0 - x coordinate
# Input: $a1 - y coordinate
# Input: $s0 - color

DrawDot:
	bltz $a0, doneDrawing # x < 0
	bltz $a1, doneDrawing # y < 0
	bgt $a0, 31, doneDrawing
	bgt $a1, 31, doneDrawing

	addi $sp, $sp, -4
	sw $ra, 0($sp)

	jal CalculateAddress

	sw $s0, 0($v0)

	lw $ra, 0($sp)
	addi $sp, $sp, 4

	doneDrawing:
		jr $ra

Draw1stPaddle:
	addi $sp, $sp, -4
	sw $ra, 0($sp) 

	li $a0, 0 # paddle-x
	li $a1, 13 # paddle-y
	jal DrawDot

	li $a0, 0 
	li $a1, 14 
	jal DrawDot

	li $a0, 0 
	li $a1, 15 
	jal DrawDot

	li $a0, 0 
	li $a1, 16 
	jal DrawDot

	li $a0, 0 
	li $a1, 17
	jal DrawDot

	li $a0, 0 
	li $a1, 18
	jal DrawDot
	
	lw $ra, 0($sp)
	addi $sp, $sp, 4

	jr $ra

Draw2ndPaddle:
	addi $sp, $sp, -4
	sw $ra, 0($sp)

	li $a0, 31
	li $a1, 13   
	jal DrawDot

	li $a0, 31
	li $a1, 14
	jal DrawDot

	li $a0, 31
	li $a1, 15
	jal DrawDot

	li $a0, 31
	li $a1, 16
	jal DrawDot

	li $a0, 31
	li $a1, 17
	jal DrawDot

	li $a0, 31
	li $a1, 18
	jal DrawDot

	lw $ra, 0($sp)
	addi $sp, $sp, 4

	jr $ra