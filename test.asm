
loop:
  beq $t7, 'w', loop
  li $v0, 12
  syscall

  move $a0, $v0
  li $v0, 11
  syscall

  j loop



