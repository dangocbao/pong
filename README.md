# pong

![alt text](images/setup.png)

An extension of pong, a 2-player game pong written in MIPS Assembly. In this version, I added the controller features, in which players can use physical actuators, such as press buttons or joysticks, to control the paddles Bitmap Display. The updated code is written in C++ for Arduino UNO board and in Python for Serial Communication. 

This is a personal project I built to practice MIPS Assembly syntax, processor reisters, memmory address, and stack frames management.

## How to play

We can use either keyboard or press button to control the movement of paddles.

Keyboard version:

Player 1 uses keyboard 'w' to move the left paddle up and 's' to move the left paddle down. Player 2 uses keyboard 'o' to move the left paddle up and 'l' to move the left paddle down. When either player wins or the ball is missed, the game state will reset (black backdrop appears for 3 seconds) then a new game state starts and score dashboard is shown in terminal. 


## Setup

Download MARS software, which supports Keyboard and Display MMIO Simulator and Bitmap Display.

Install pynput and pySerial libraries in Python.

Connect a microcontroller board to your computer. In this project I wired components based on Arduino UNO board.

## Run

Arduino:
Build and upload code in file /pong-v2/controllers/arduino/src/main.cpp to microcontroller.

Python: 
Run `make python`

Mars: 
1. Open the Mars .jar file by run  `make mars`
2. Load the pong.asm file into Mars with File -> Open.
3. Go to Run -> Assemble
4. Go to tools -> Bitmap Display
5. Configure the Bitmap Display: unit width 8, unit height 8, display width 256, display height 256, base address 0x10040000
6. Go to tools -> Keyboard and Display MMIO Simulator
7. Press connect to MIPS on both of the displays
8. Go to Run -> Go

Type the control keys in the lower portion of the Keyboard and Display Simulator

## Wiring

| Pin | Role in current code |
| ------------ | -------------------------------------------------------------------------------------------------------------- |
| `pin 8` | 1st player with left paddle move up (similar with key 'w') |
| `pin 9` | 1st player with left paddle move down (similar with key 's') |
| `pin 10` | 2nd player with right paddle move up (similar with key 'o') |
| `pin 11` | 2nd player with right paddle move down (similar with key 'l') |

![alt text](images/breadboard.png)

## Register usage

| Register | Role in current code |
| ------------ | -------------------------------------------------------------------------------------------------------------- |
| `$zero` | Always contains 0. Used for comparisons and conditional branches. |
| `$a0` | Argument register. Used to pass arguments to syscalls (e.g. sleep duration, string address, integer value), and to provide PRNG ID and seed in `random`. |
| `$a1` | X coordinate for `draw_dot`; also used to pass the upper bound to the random integer syscall. |
| `$a2` | Y coordinate for `draw_dot`. |
| `$a3` | Color for `draw_dot`. |
| `$v0` | Stores syscall service number; stores pixel address returned by `calculate_address`; stores keyboard input returned by `poll_keyboard`. |
| `$s0` | Score of 1st Player. |
| `$s1` | X coordinate of the ball, which is randomized by `random`. |
| `$s2` | Y coordinate of the ball, which is randomized by `random`. |
| `$s3` | Velocity in X direction of the ball (`dx`). |
| `$s4` | Velocity in Y direction of the ball (`dy`). |
| `$s5` | Top Y coordinate of the left paddle (1st player), which is updated whenever the paddle moves. |
| `$s6` | Top Y coordinate of the right paddle (2nd player), which is updated whenever the paddle moves. |
| `$s7` | Score of 2nd Player. |
| `$t0` | Temporary register to calculate pixel addresses in `calculate_address`; also stores the upper Y bound of the paddles. |
| `$t1` | Temporary register to calculate pixel addresses in `calculate_address`. |
| `$t2` | Stores `nextX` of the ball before updating its position. |
| `$t3` | Stores `nextY` of the ball before updating its position. |
| `$t4` | Counter for left paddle drawing, which is stored in the stack frame; also used for paddle collision detection. |
| `$t5` | Counter for right paddle drawing, which is stored in the stack frame; also used for paddle collision detection. |
| `$t6` | Temporary register to store the result of paddle collision detection (`$t4 AND $t5`). |
| `$t7` | Stores keyboard input returned by `poll_keyboard` for `"w/s/o/l"` key detection. |
| `$t8`, `$t9` | Currently unused temporary registers. |
| `$sp` | Stack pointer, which points to the top of the stack. Used to allocate stack frames and temporarily store values such as `$a0`, `$ra`, and local variables. |
| `$ra` | Contains the return address after a `jal` instruction. Procedures that call other procedures must save `$ra` on the stack if they need to return to their original caller. |


## Syscalls used in the project

| Syscall code (`$v0`) | Service | Arguments | Usage in current code |
| ------------ | -------------------------------------------------------------------------------------------------------------- | ------------------------------ | --------------------------------------------- |
| `1` | Print Integer | `$a0`: integer to print | Print player scores and current round. |
| `4` | Print String | `$a0`: address of null-terminated string | Print round information, player scores, and separators. |
| `10` | Exit | None | Terminate the program. |
| `30` | System Time | `$a0`: lower 32 bits of system time; `$a1`: upper 32 bits | Retrieve the current system time to use as a random seed. |
| `32` | Sleep | `$a0`: sleep duration in milliseconds | Pause execution between frames and before restarting a round. |
| `40` | Set Seed | `$a0`: PRNG ID; `$a1`: seed value | Initialize the pseudo-random number generator. |
| `42` | Random Int Range | `$a0`: PRNG ID; `$a1`: upper bound (exclusive) | Generate random X and Y coordinates for the ball. |


## Todo

- [x] Define game state: ball position, paddle position
- [x] Define ball's velocity
- [x] Draw the paddles
- [x] Add game loop with a fixed frame delay
- [x] Draw and move the ball based on its velocity
- [x] Detect wall collision and bounce the ball
- [x] Read keyboard input and move the paddle
- [x] Keep the paddle inside the screen bounds
- [x] Detect paddle collision and bounce the ball
- [x] Randomize the position of ball each game
- [x] Detect when the ball is missed
- [x] Reset the ball and paddle after a miss
- [x] Add score and show dashboard
- [x] Add game-over and restart handling