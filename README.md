## pong

Game pong written in MIPS Assembly.

## Run

Download MARS software or use MARS VSCode extension.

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
- [x] Randomize the position of ball each game within central area 
- [ ] Detect when the ball is missed
- [ ] Reset the ball and paddle after a miss
- [ ] Add score or remaining lives
- [ ] Add game-over and restart handling


# Registers

| Register | Vai trò trong code hiện tại |
|---|---|
| `$a0` | Dùng cho syscall sleep. |
| `$a1` | Tọa độ X khi vẽ `DrawDot`. |
| `$a2` | Tọa độ Y khi vẽ `DrawDot`. |
| `$a3` | Nạp màu khi vẽ `DrawDot`. |
| `$s1` | Tọa độ X của bóng. |
| `$s2` | Tọa độ Y của bóng. |
| `$s3` | Vận tốc X của bóng. |
| `$s4` | Vận tốc Y của bóng. |
| `$s5` | Tọa độ Y lower bound của left (1st) paddle, cần track mỗi vòng loop. |
| `$s6` | Tọa độ Y lower bound của right (2nd) paddle, cần track mỗi vòng loop. |
| `$t0`, `$t1` | Register tạm để tính địa chỉ pixel trong `CalculateAddress`, đồng thời là biến tạm counter để vẽ Paddle được lưu trong stack frame. |
| `$t2`, `$t3` | Lần lượt giữ `nextX`, `nextY` để dùng lại sau khi gọi các procedure vẽ. |
| `$t4`, `$t5` | Biến tạm cho tọa độ Y của 2 paddle. |
| `$v0` | Chứa địa chỉ pixel do `CalculateAddress` trả về; cũng chứa mã syscall, ví dụ `32` để sleep. |
| `$sp` | Trỏ tới đỉnh stack; dùng để lưu tạm `$a0` hoặc cất `$ra`. |
| `$ra` | Chứa địa chỉ quay về sau lệnh `jal`; các procedure lưu nó lên stack nếu tiếp tục gọi procedure khác. |
