#define _POSIX_C_SOURCE 199309L

#include <stdint.h>
#include <time.h>

#define SCREEN_WIDTH       32
#define SCREEN_HEIGHT      32
#define SCREEN_MAX_X       31
#define SCREEN_MAX_Y       31
#define SCREEN_CELLS       1024

#define PADDLE_HEIGHT      6
#define LEFT_PADDLE_X      0
#define RIGHT_PADDLE_X     31

#define FRAME_DELAY_MS     16
#define COLOR_BLACK        0x000000u
#define COLOR_RED          0xFF0000u

/*
 * This array plays the role of the MARS framebuffer at 0x10040000.
 * It makes this reference program safe to compile and run on a normal host.
 */
static volatile uint32_t framebuffer[SCREEN_CELLS];
static volatile uint32_t *const framebuffer_base = framebuffer;

/* Equivalent to returning the new dx in $v0 and the new dy in $v1. */
typedef struct {
	int x;
	int y;
} Velocity;

static Velocity ResolveWallCollision(
	int current_x,
	int current_y,
	int velocity_x,
	int velocity_y
);
static void ClearScreen(void);
static void DrawPaddle(int x, int top_y, int height, uint32_t color);
static void DrawDot(int x, int y, uint32_t color);
static volatile uint32_t *CalculateAddress(int x, int y);
static void SleepFrame(void);

int main(void)
{
	/* These local variables correspond to game state in $s0-$s5. */
	int ball_x = 1;             /* $s0 */
	int ball_y = 3;             /* $s1 */
	int ball_velocity_x = 1;    /* $s2 */
	int ball_velocity_y = 1;    /* $s3 */
	int left_paddle_y = 13;     /* $s4 */
	int right_paddle_y = 13;    /* $s5 */

	for (;;) {
		/* Update: resolve wall collisions, then commit the new state. */
		Velocity resolved_velocity = ResolveWallCollision(
			ball_x,
			ball_y,
			ball_velocity_x,
			ball_velocity_y
		);

		ball_velocity_x = resolved_velocity.x;
		ball_velocity_y = resolved_velocity.y;
		ball_x += ball_velocity_x;
		ball_y += ball_velocity_y;

		/* Render a complete frame from the current game state. */
		ClearScreen();
		DrawPaddle(
			LEFT_PADDLE_X,
			left_paddle_y,
			PADDLE_HEIGHT,
			COLOR_RED
		);
		DrawPaddle(
			RIGHT_PADDLE_X,
			right_paddle_y,
			PADDLE_HEIGHT,
			COLOR_RED
		);
		DrawDot(ball_x, ball_y, COLOR_RED);

		SleepFrame();
	}
}

static Velocity ResolveWallCollision(
	int current_x,
	int current_y,
	int velocity_x,
	int velocity_y
)
{
	Velocity resolved_velocity = {velocity_x, velocity_y};
	int next_x = current_x + velocity_x;
	int next_y = current_y + velocity_y;

	if (next_x < 0 || next_x > SCREEN_MAX_X) {
		resolved_velocity.x = -resolved_velocity.x;
	}

	if (next_y < 0 || next_y > SCREEN_MAX_Y) {
		resolved_velocity.y = -resolved_velocity.y;
	}

	return resolved_velocity;
}

static void ClearScreen(void)
{
	volatile uint32_t *current_pixel = framebuffer_base;
	int pixels_remaining = SCREEN_CELLS;

	while (pixels_remaining > 0) {
		*current_pixel = COLOR_BLACK;
		current_pixel++;
		pixels_remaining--;
	}
}

static void DrawPaddle(int x, int top_y, int height, uint32_t color)
{
	int current_y = top_y;
	int pixels_remaining = height;

	while (pixels_remaining > 0) {
		DrawDot(x, current_y, color);
		current_y++;
		pixels_remaining--;
	}
}

static void DrawDot(int x, int y, uint32_t color)
{
	if (x < 0 || y < 0 || x > SCREEN_MAX_X || y > SCREEN_MAX_Y) {
		return;
	}

	volatile uint32_t *pixel_address = CalculateAddress(x, y);
	*pixel_address = color;
}

static volatile uint32_t *CalculateAddress(int x, int y)
{
	int pixel_index = y * SCREEN_WIDTH + x;

	/* Pointer arithmetic scales the index by sizeof(uint32_t), which is 4. */
	return framebuffer_base + pixel_index;
}

static void SleepFrame(void)
{
	struct timespec delay = {
		.tv_sec = 0,
		.tv_nsec = FRAME_DELAY_MS * 1000000L,
	};

	nanosleep(&delay, 0);
}
