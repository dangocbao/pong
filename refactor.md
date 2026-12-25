
Điểm quan trọng nhất của bản refactor là thiết lập “quyền sở hữu register”: `main` sở hữu game state, còn các procedure chỉ nhận input và trả output. Nhờ vậy, khi thêm input, collision và score, bạn biết chính xác đoạn code nào được phép thay đổi trạng thái game.

## 1. Thay magic number bằng `.eqv`

Phần đầu [pong.asm:1](/home/livensmi1e/workspace/dev/pong/pong.asm:1):

```asm
.eqv SCREEN_WIDTH       32
.eqv SCREEN_HEIGHT      32
.eqv SCREEN_MAX_X       31
.eqv SCREEN_MAX_Y       31
.eqv SCREEN_CELLS       1024
.eqv FRAMEBUFFER_BASE   0x10040000
```

`.eqv` định nghĩa một constant cho assembler. Ví dụ:

```asm
li $t0, FRAMEBUFFER_BASE
```

Khi assemble, MARS thay `FRAMEBUFFER_BASE` bằng `0x10040000`.

Khác với `.word`:

```asm
Red: .word 0xFF0000
```

`.word` tạo một ô nhớ thật trong `.data`, do đó phải đọc bằng:

```asm
lw $s0, Red
```

Trong khi `.eqv` không chiếm memory và có thể dùng trực tiếp:

```asm
li $a2, COLOR_RED
```

Với những giá trị không thay đổi trong lúc game chạy như màu, kích thước màn hình và frame delay, `.eqv` phù hợp hơn.

Lợi ích khác là code thể hiện ý nghĩa:

```asm
bgt $t0, SCREEN_MAX_X, resolve_wall_bounce_x
```

dễ hiểu hơn:

```asm
bgt $t0, 31, resolve_wall_bounce_x
```

## 2. Game state chuyển sang `$s` register

Register map nằm tại [pong.asm:18](/home/livensmi1e/workspace/dev/pong/pong.asm:18):

| Register | Game state |
|---|---|
| `$s0` | Ball X |
| `$s1` | Ball Y |
| `$s2` | Ball velocity X |
| `$s3` | Ball velocity Y |
| `$s4` | Top Y của paddle trái |
| `$s5` | Top Y của paddle phải |

Khởi tạo:

```asm
li $s0, 1
li $s1, 3
li $s2, 1
li $s3, 1
li $s4, 13
li $s5, 13
```

Trong code cũ, game state nằm trong `$a0–$a3`. Vấn đề là `$a` register được thiết kế để truyền argument:

```asm
$a0-$a3 = procedure arguments
```

Mỗi lần gọi procedure, bạn thường phải thay đổi chúng. Vì vậy chúng không phù hợp để giữ state lâu dài.

### Quy tắc đang được áp dụng

- `$s0–$s5`: state tồn tại qua nhiều frame.
- `$a0–$a3`: input tạm thời của một procedure.
- `$v0–$v1`: kết quả procedure trả về.
- `$t0–$t9`: tính toán tạm thời.
- `$ra`: địa chỉ để quay lại sau `jal`.
- `$sp`: quản lý stack.

Quan trọng hơn, `main` là nơi duy nhất thay đổi `$s0–$s5`. Procedure không âm thầm sửa game state.

## 3. Truyền bản sao của state vào procedure

Trong game loop [pong.asm:36](/home/livensmi1e/workspace/dev/pong/pong.asm:36):

```asm
move $a0, $s0
move $a1, $s1
move $a2, $s2
move $a3, $s3
jal ResolveWallCollision
```

Ý nghĩa là:

```text
ResolveWallCollision(
    ball_x,
    ball_y,
    velocity_x,
    velocity_y
)
```

Procedure trả lại vận tốc mới:

```asm
move $s2, $v0
move $s3, $v1
```

Sau đó `main` commit vị trí mới:

```asm
addu $s0, $s0, $s2
addu $s1, $s1, $s3
```

Đây là pattern tương đương với code cấp cao:

```c
(dx, dy) = resolveWallCollision(x, y, dx, dy);
x = x + dx;
y = y + dy;
```

Procedure collision không trực tiếp sửa state. Nó chỉ nhận input, tính toán và trả output. Điều này làm procedure dễ đọc, dễ test và ít side effect.

## 4. `move` là pseudo-instruction

Ví dụ:

```asm
move $a0, $s0
```

Nó copy giá trị từ `$s0` sang `$a0`.

`move` là pseudo-instruction — MARS sẽ chuyển nó thành một instruction thực tương tự:

```asm
addu $a0, $s0, $zero
```

Vì `$zero` luôn bằng `0`:

```text
$s0 + 0 = $s0
```

Pseudo-instruction được dùng để code dễ đọc hơn và hoàn toàn phù hợp với mục tiêu học MIPS bằng MARS.

## 5. Collision được biến thành một procedure rõ ràng

Procedure tại [pong.asm:72](/home/livensmi1e/workspace/dev/pong/pong.asm:72) có contract:

```asm
# Input:
#   $a0: current x
#   $a1: current y
#   $a2: current velocity x
#   $a3: current velocity y
# Output:
#   $v0: resolved velocity x
#   $v1: resolved velocity y
# Clobbers: $t0, $t1
```

`Clobbers` không phải cú pháp MIPS. Nó là documentation, cho người gọi biết procedure có thể phá giá trị trong những register nào.

Đầu tiên, procedure mặc định trả lại vận tốc hiện tại:

```asm
move $v0, $a2
move $v1, $a3
```

Sau đó tính vị trí X tiếp theo:

```asm
addu $t0, $a0, $a2
```

Tương đương:

```c
next_x = x + dx;
```

Kiểm tra biên:

```asm
bltz $t0, resolve_wall_bounce_x
bgt  $t0, SCREEN_MAX_X, resolve_wall_bounce_x
```

- `bltz`: branch if less than zero.
- `bgt`: branch if greater than.
- `$t0`: register tạm giữ `next_x`.

Đảo vận tốc:

```asm
subu $v0, $zero, $v0
```

Tương đương:

```text
$v0 = 0 - $v0
```

hay:

```c
dx = -dx;
```

`subu` được dùng thay cho `neg` để cho thấy phép tính thực sự. `neg` cũng là một pseudo-instruction.

Sau khi kiểm tra X, code tiếp tục kiểm tra Y. Vì vậy nếu ball chạm góc, cả X và Y đều có thể được đảo trong cùng một lần gọi.

## 6. `addu`, `addiu` và `subu`

Bản mới dùng:

```asm
addu
addiu
subu
```

Chữ `u` ở đây không có nghĩa là chỉ dùng được với số unsigned. Điểm khác biệt chính là các instruction này không tạo exception khi signed overflow.

Ví dụ:

```asm
addu $s0, $s0, $s2
```

vẫn hoạt động bình thường khi `$s2 = -1`.

```asm
addiu $t1, $t1, -1
```

cũng hoàn toàn hợp lệ.

Với địa chỉ, counter, tọa độ và stack pointer, `addu/addiu/subu` thường được sử dụng vì ta không muốn chương trình trap do overflow signed.

## 7. Bỏ logic `andi ..., 31`

Code cũ có:

```asm
add $a0, $a0, $a2
andi $a0, 31
```

`andi 31` giữ lại 5 bit cuối, tương đương modulo 32 đối với giá trị phù hợp:

```text
value & 31
```

Điều này có thể làm tọa độ wrap từ `32` về `0`, hoặc từ `-1` thành `31`. Nó che giấu lỗi collision và chỉ đúng khi kích thước là lũy thừa của hai.

Bản mới giải quyết collision trước, rồi mới commit:

```asm
jal ResolveWallCollision

move $s2, $v0
move $s3, $v1
addu $s0, $s0, $s2
addu $s1, $s1, $s3
```

Vì thế không cần `andi`.

## 8. Render toàn bộ frame

Mỗi frame hiện có thứ tự:

```text
Update ball
    ↓
Clear framebuffer
    ↓
Draw left paddle
    ↓
Draw right paddle
    ↓
Draw ball
    ↓
Sleep
```

`ClearScreen` tại [pong.asm:104](/home/livensmi1e/workspace/dev/pong/pong.asm:104):

```asm
li $t0, FRAMEBUFFER_BASE
li $t1, SCREEN_CELLS
```

- `$t0`: địa chỉ pixel hiện tại.
- `$t1`: số pixel còn phải xóa.

Loop:

```asm
clear_screen_loop:
    sw $zero, 0($t0)
    addiu $t0, $t0, 4
    addiu $t1, $t1, -1
    bgtz $t1, clear_screen_loop
```

`$zero` luôn chứa `0`, và màu `0x000000` là màu đen:

```asm
sw $zero, 0($t0)
```

Mỗi pixel là một word 4 byte, nên địa chỉ tăng 4:

```asm
addiu $t0, $t0, 4
```

`bgtz` nghĩa là branch nếu giá trị lớn hơn zero.

Cách render toàn bộ frame đơn giản hơn việc:

1. Xóa vị trí cũ của ball.
2. Di chuyển ball.
3. Vẽ vị trí mới.
4. Xử lý trường hợp ball chồng lên paddle.

Với màn hình 32×32 chỉ có 1024 pixel, sự đơn giản này đáng giá hơn việc tối ưu sớm.

## 9. Gộp hai paddle thành một procedure

Code cũ có `Draw1stPaddle` và `Draw2ndPaddle`, mỗi procedure gọi `DrawDot` sáu lần.

Bây giờ chỉ còn một procedure [DrawPaddle](/home/livensmi1e/workspace/dev/pong/pong.asm:120):

```asm
# $a0: x
# $a1: top y
# $a2: height
# $a3: color
```

Paddle trái:

```asm
li $a0, LEFT_PADDLE_X
move $a1, $s4
li $a2, PADDLE_HEIGHT
li $a3, COLOR_RED
jal DrawPaddle
```

Paddle phải:

```asm
li $a0, RIGHT_PADDLE_X
move $a1, $s5
li $a2, PADDLE_HEIGHT
li $a3, COLOR_RED
jal DrawPaddle
```

Đây là tư duy abstraction trong assembly: tìm phần giống nhau, biến phần khác nhau thành argument.

## 10. Stack trong `DrawPaddle`

`DrawPaddle` gọi `DrawDot`, nên nó là non-leaf procedure. Nó phải giữ `$ra`, vì `jal DrawDot` sẽ ghi một return address mới vào `$ra`.

Nó cũng cần giữ các argument qua nhiều vòng lặp.

Stack được cấp phát:

```asm
addiu $sp, $sp, -20
```

Stack tăng về phía địa chỉ thấp, nên trừ 20 tạo ra năm ô word:

| Offset | Nội dung |
|---:|---|
| `0($sp)` | Color |
| `4($sp)` | Số pixel còn lại |
| `8($sp)` | Current Y |
| `12($sp)` | X |
| `16($sp)` | `$ra` |

Lưu dữ liệu:

```asm
sw $ra, 16($sp)
sw $a0, 12($sp)
sw $a1, 8($sp)
sw $a2, 4($sp)
sw $a3, 0($sp)
```

Tại sao không giữ chúng trong `$t0–$t3`?

Vì loop gọi:

```asm
jal DrawDot
```

Theo convention, procedure được gọi có quyền thay đổi `$t*`. Do đó những giá trị phải sống qua `jal` được đặt trên stack.

Trong mỗi vòng:

```asm
lw $a0, 12($sp)  # x
lw $a1, 8($sp)   # current y
lw $a2, 0($sp)   # color
jal DrawDot
```

Lưu ý `$a2` ban đầu là `height`, nhưng khi gọi `DrawDot`, `$a2` được tái sử dụng làm `color`. Việc này an toàn vì height đã được lưu tại `4($sp)`.

Sau khi vẽ:

```asm
lw $t0, 8($sp)
addiu $t0, $t0, 1
sw $t0, 8($sp)
```

Tức là:

```c
current_y++;
```

Sau đó:

```asm
lw $t0, 4($sp)
addiu $t0, $t0, -1
sw $t0, 4($sp)
```

Tức là:

```c
pixels_remaining--;
```

Kết thúc procedure:

```asm
lw $ra, 16($sp)
addiu $sp, $sp, 20
jr $ra
```

Luôn nhớ pattern:

```text
Cấp phát stack
→ lưu dữ liệu
→ làm việc
→ khôi phục dữ liệu
→ trả stack về vị trí cũ
→ return
```

## 11. `DrawDot` nhận màu qua `$a2`

Contract mới tại [pong.asm:161](/home/livensmi1e/workspace/dev/pong/pong.asm:161):

```asm
# $a0: x
# $a1: y
# $a2: color
```

Đây là cách dùng argument register tự nhiên hơn code cũ:

```asm
# $s0: color
```

`DrawDot` gọi `CalculateAddress`, nên phải giữ `$ra`. Nó cũng giữ color để dùng sau lời gọi:

```asm
addiu $sp, $sp, -8
sw $ra, 4($sp)
sw $a2, 0($sp)

jal CalculateAddress
```

Sau khi nhận địa chỉ trong `$v0`:

```asm
lw $t0, 0($sp)
sw $t0, 0($v0)
```

Tương đương:

```c
*pixel_address = color;
```

Sau đó khôi phục `$ra` và stack:

```asm
lw $ra, 4($sp)
addiu $sp, $sp, 8
```

Nếu tọa độ ngoài màn hình, procedure branch thẳng đến `draw_dot_done` trước khi tạo stack, nên không cần restore:

```asm
bltz $a0, draw_dot_done
...
draw_dot_done:
    jr $ra
```

## 12. Tính địa chỉ framebuffer rõ ràng hơn

Procedure tại [pong.asm:189](/home/livensmi1e/workspace/dev/pong/pong.asm:189) sử dụng công thức:

```text
address = base + ((y * width + x) * 4)
```

Code:

```asm
li $t0, SCREEN_WIDTH
mul $v0, $a1, $t0
```

Tính:

```text
y * SCREEN_WIDTH
```

Thêm X:

```asm
addu $v0, $v0, $a0
```

Nhân 4:

```asm
sll $v0, $v0, 2
```

`sll` là shift left logical:

```text
value << 2 = value * 4
```

Vì mỗi pixel trong Bitmap Display là một word 4 byte.

Cuối cùng cộng base address:

```asm
li $t0, FRAMEBUFFER_BASE
addu $v0, $v0, $t0
```

Code cũ dùng:

```asm
sll $t1, $a1, 7
```

Nó nhanh và đúng vì:

```text
y * 128 = y * 32 * 4
```

Nhưng công thức mới dễ đọc và thể hiện rõ quan hệ giữa `x`, `y`, width và kích thước pixel.

## 13. Leaf và non-leaf procedure

Có hai loại procedure trong code:

### Leaf procedure

Không gọi procedure khác:

- `ResolveWallCollision`
- `ClearScreen`
- `CalculateAddress`
- `SleepFrame`

Chúng không cần save `$ra`, vì không có `jal` nào ghi đè `$ra`.

Ví dụ:

```asm
CalculateAddress:
    ...
    jr $ra
```

### Non-leaf procedure

Có gọi procedure khác:

- `DrawPaddle` gọi `DrawDot`.
- `DrawDot` gọi `CalculateAddress`.

Chúng phải save `$ra` trước `jal` và restore trước `jr $ra`.

Đây là một trong những pattern quan trọng nhất khi viết procedure trong assembly.

## 14. Sleep được tách thành procedure

Code cũ đặt syscall trực tiếp trong game loop và phải save `$a0`, vì `$a0` lúc đó vừa là ball X vừa là argument cho syscall.

Bây giờ ball X nằm trong `$s0`, nên syscall có thể tự do sử dụng `$a0`:

```asm
SleepFrame:
    li $v0, 32
    li $a0, FRAME_DELAY_MS
    syscall
    jr $ra
```

Game loop chỉ cần:

```asm
jal SleepFrame
```

Procedure này clobber `$v0` và `$a0`, nhưng không ảnh hưởng game state.

## 15. Lỗi fall-through ban đầu đã biến mất

Code cũ đặt:

```asm
main:
    li $a2, 1

left_right:
    neg $a2, $a2
```

CPU chạy tuần tự nên ngay sau khởi tạo, nó đi vào `left_right` và đảo vận tốc.

Bản mới sau khởi tạo đi thẳng vào:

```asm
game_loop:
```

Collision label nằm trong procedure riêng và chỉ được chạy khi branch tới nó.

## 16. Một frame đầu tiên chạy thế nào?

State ban đầu:

```text
x  = 1
y  = 3
dx = 1
dy = 1
```

`ResolveWallCollision` tính:

```text
next_x = 1 + 1 = 2
next_y = 3 + 1 = 4
```

Không collision nên trả:

```text
v0 = 1
v1 = 1
```

`main` commit:

```text
x = 1 + 1 = 2
y = 3 + 1 = 4
```

Sau đó:

- Clear màn hình.
- Vẽ paddle trái.
- Vẽ paddle phải.
- Vẽ ball tại `(2, 4)`.
- Sleep 16 ms.

Vì update xảy ra trước render, vị trí đầu tiên nhìn thấy là `(2, 4)`, không phải `(1, 3)`. Đây là hệ quả có chủ đích của thứ tự `update → render`.

## 17. Tư duy nên giữ khi tiếp tục project

Khi thêm một tính năng, hãy tự hỏi ba câu:

1. Dữ liệu này là game state lâu dài hay chỉ là giá trị tạm?
2. Procedure này nhận gì và trả gì?
3. Giá trị nào phải sống qua một lệnh `jal`?

Ví dụ khi thêm keyboard:

```text
ReadInput trả action trong $v0
main đọc $v0
main thay đổi $s4 hoặc $s5
```

Không nên để `ReadInput` tự sửa `$s4/$s5`, vì khi đó ownership của state lại trở nên mơ hồ.

Đó là tư duy cốt lõi của bản refactor: register không chỉ là nơi “còn trống để chứa dữ liệu”; mỗi nhóm register có một vai trò và một chủ sở hữu rõ ràng.