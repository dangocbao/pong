.data
	Red: .word 0xFF0000
	Blue: .word 0x0000FF
	Black: .word 0x000

.text

.globl main

main:
	
	reset:
		li $a0, 0
		li $a1, 0
		j loop
	
	handle0case:
		lw $a2, Red
		jal DrawDot

		addi $sp, $sp, -4
		sw $a0, 0($sp)

		li $v0, 32
		li $a0, 100
		syscall

		lw $a0, 0($sp)
		addi $sp, $sp, 4

		lw $a2, Black
		jal DrawDot
		addi $a0, $a0, 1
		addi $a1, $a1, 1
		j loop

	loop: 
		beqz $a0, handle0case

		lw $a2, Black
		jal DrawDot
		addi $a0, $a0, 1
		addi $a1, $a1, 1
		lw $a2, Red
		jal DrawDot
		
		beq $a0, 31, reset
		
		# sleep 
		addi $sp, $sp, -4 
		sw $a0, 0($sp)

		li $v0, 32
		li $a0, 100
		syscall

		lw $a0, 0($sp)
		addi $sp, $sp, 4

		j loop

	
	# jal Draw1stPaddle
	# jal Draw2ndPaddle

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
# Input: $a2 - color

DrawDot:
	bltz $a0, doneDrawing # x < 0
	bltz $a1, doneDrawing # y < 0
	bgt $a0, 31, doneDrawing
	bgt $a1, 31, doneDrawing

	addi $sp, $sp, -4
	sw $ra, 0($sp)

	jal CalculateAddress

	sw $a2, 0($v0)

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