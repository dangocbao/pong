.eqv SCREEN_WIDTH       32
.eqv SCREEN_HEIGHT      32
.eqv SCREEN_MAX_X       31    # SCREEN_WIDTH - 1
.eqv SCREEN_MAX_Y       31    # SCREEN_HEIGHT - 1
.eqv SCREEN_CELLS       1024  # SCREEN_WIDTH * SCREEN_HEIGHT
.eqv FRAMEBUFFER_BASE   0x10040000

.eqv PADDLE_HEIGHT      6
.eqv LEFT_PADDLE_X      0
.eqv RIGHT_PADDLE_X     31

.eqv FRAME_DELAY_MS     16
.eqv COLOR_RED          0xFF0000

.text
.globl main

# Game-state register ownership:
#   $s0: ball x
#   $s1: ball y
#   $s2: ball velocity x
#   $s3: ball velocity y
#   $s4: left paddle top y
#   $s5: right paddle top y
#
# main owns these registers. Procedures receive copies through $a0-$a3 and do
# not modify the game-state registers directly.
main:
	li $s0, 1
	li $s1, 3
	li $s2, 1
	li $s3, 1
	li $s4, 13
	li $s5, 13

game_loop:
	# Update: resolve wall collisions, then commit the new ball position.
	move $a0, $s0
	move $a1, $s1
	move $a2, $s2
	move $a3, $s3
	jal ResolveWallCollision

	move $s2, $v0
	move $s3, $v1
	addu $s0, $s0, $s2
	addu $s1, $s1, $s3

	# Render a complete frame from the current game state.
	jal ClearScreen

	li $a0, LEFT_PADDLE_X
	move $a1, $s4
	li $a2, PADDLE_HEIGHT
	li $a3, COLOR_RED
	jal DrawPaddle

	li $a0, RIGHT_PADDLE_X
	move $a1, $s5
	li $a2, PADDLE_HEIGHT
	li $a3, COLOR_RED
	jal DrawPaddle

	move $a0, $s0
	move $a1, $s1
	li $a2, COLOR_RED
	jal DrawDot

	jal SleepFrame
	j game_loop

# ResolveWallCollision: Return the ball velocity for the next movement.
# Input:
#   $a0: current x
#   $a1: current y
#   $a2: current velocity x
#   $a3: current velocity y
# Output:
#   $v0: resolved velocity x
#   $v1: resolved velocity y
# Clobbers: $t0, $t1
ResolveWallCollision:
	move $v0, $a2
	move $v1, $a3

	addu $t0, $a0, $a2
	bltz $t0, resolve_wall_bounce_x
	bgt $t0, SCREEN_MAX_X, resolve_wall_bounce_x
	j resolve_wall_check_y

resolve_wall_bounce_x:
	subu $v0, $zero, $v0

resolve_wall_check_y:
	addu $t1, $a1, $a3
	bltz $t1, resolve_wall_bounce_y
	bgt $t1, SCREEN_MAX_Y, resolve_wall_bounce_y
	jr $ra

resolve_wall_bounce_y:
	subu $v1, $zero, $v1
	jr $ra

# ClearScreen: Fill the framebuffer with black.
# Input: none
# Output: none
# Clobbers: $t0, $t1
ClearScreen:
	li $t0, FRAMEBUFFER_BASE
	li $t1, SCREEN_CELLS

clear_screen_loop:
	sw $zero, 0($t0)
	addiu $t0, $t0, 4
	addiu $t1, $t1, -1
	bgtz $t1, clear_screen_loop

	jr $ra

# DrawPaddle: Draw a vertical paddle.
# Input:
#   $a0: x
#   $a1: top y
#   $a2: height
#   $a3: color
# Output: none
# Clobbers: $v0, $a0, $a1, $a2, $t0, $t1
DrawPaddle:
	# Stack locals are needed because DrawDot may overwrite argument and
	# temporary registers.
	addiu $sp, $sp, -20
	sw $ra, 16($sp)
	sw $a0, 12($sp)  # x
	sw $a1, 8($sp)   # current y
	sw $a2, 4($sp)   # pixels remaining
	sw $a3, 0($sp)   # color

draw_paddle_loop:
	lw $t0, 4($sp)
	blez $t0, draw_paddle_done

	lw $a0, 12($sp)
	lw $a1, 8($sp)
	lw $a2, 0($sp)
	jal DrawDot

	lw $t0, 8($sp)
	addiu $t0, $t0, 1
	sw $t0, 8($sp)

	lw $t0, 4($sp)
	addiu $t0, $t0, -1
	sw $t0, 4($sp)
	j draw_paddle_loop

draw_paddle_done:
	lw $ra, 16($sp)
	addiu $sp, $sp, 20
	jr $ra

# DrawDot: Draw one unit square when its coordinate is on screen.
# Input:
#   $a0: x
#   $a1: y
#   $a2: color
# Output: none
# Clobbers: $v0, $t0, $t1
DrawDot:
	bltz $a0, draw_dot_done
	bltz $a1, draw_dot_done
	bgt $a0, SCREEN_MAX_X, draw_dot_done
	bgt $a1, SCREEN_MAX_Y, draw_dot_done

	# Preserve both the return address and color across CalculateAddress.
	addiu $sp, $sp, -8
	sw $ra, 4($sp)
	sw $a2, 0($sp)

	jal CalculateAddress

	lw $t0, 0($sp)
	sw $t0, 0($v0)
	lw $ra, 4($sp)
	addiu $sp, $sp, 8

draw_dot_done:
	jr $ra

# CalculateAddress: Convert a coordinate into a framebuffer address.
# Formula: FRAMEBUFFER_BASE + ((y * SCREEN_WIDTH + x) * 4)
# Input:
#   $a0: x
#   $a1: y
# Output:
#   $v0: address of the unit square
# Clobbers: $t0
CalculateAddress:
	li $t0, SCREEN_WIDTH
	mul $v0, $a1, $t0
	addu $v0, $v0, $a0
	sll $v0, $v0, 2
	li $t0, FRAMEBUFFER_BASE
	addu $v0, $v0, $t0
	jr $ra

# SleepFrame: Pause until the next frame.
# Input: none
# Output: none
# Clobbers: $v0, $a0
SleepFrame:
	li $v0, 32
	li $a0, FRAME_DELAY_MS
	syscall
	jr $ra
