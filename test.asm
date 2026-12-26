.data
  message1st: .asciiz "score of 1st player:"


.text

main:
  li $v0, 4
  la $a0, message1st
  syscall

  li $v0, 1
  li $a0, 2
  syscall




