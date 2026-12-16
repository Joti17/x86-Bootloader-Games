typedef unsigned char uint8_t;
typedef unsigned short uint16_t;

#define PADDLE_WIDTH 5
#define PADDLE_HEIGHT 30
#define PADDLE_OFFSET 10
#define SCREEN_WIDTH 320
#define PADDLE_RIGHT_OFFSET SCREEN_WIDTH - PADDLE_OFFSET - PADDLE_WIDTH

void draw_rectangle(uint16_t x, uint16_t y, uint16_t dx, uint16_t dy);

void draw_paddle(uint16_t y, uint16_t paddle2_y) {
    draw_rectangle(PADDLE_OFFSET, y, PADDLE_WIDTH, PADDLE_HEIGHT);
    draw_rectangle(PADDLE_RIGHT_OFFSET, paddle2_y, PADDLE_WIDTH, PADDLE_HEIGHT);
}


void draw_rectangle(uint16_t x, uint16_t y, uint16_t dx, uint16_t dy) {
    uint16_t pos = x + y * SCREEN_WIDTH;
    uint8_t* framebuffer = (uint8_t*)0;

    uint16_t i, j;

    for (i = 0; i < dy; i++) {
        for (j = 0; j < dx; j++) {
            framebuffer[pos + j] = 1;
        }

        pos += SCREEN_WIDTH;
    }
}