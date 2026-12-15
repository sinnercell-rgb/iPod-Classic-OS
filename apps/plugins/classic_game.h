/* SPDX-License-Identifier: GPL-2.0-or-later */
#include "plugin.h"
#define INK LCD_RGBPACK(21,29,40)
#define WHITE LCD_RGBPACK(255,255,255)
#define BLUE LCD_RGBPACK(21,103,191)
#define GREY LCD_RGBPACK(84,101,119)

static void text_at(int x, int y, const char *s, unsigned color)
{
    int w,h;
    rb->lcd_getstringsize(s,&w,&h);
    rb->lcd_set_foreground(color);
    rb->lcd_set_drawmode(DRMODE_FG);
    rb->lcd_putsxy(x-w/2,y,s);
    rb->lcd_set_drawmode(DRMODE_SOLID);
}
static void stripe(int x,int y,int width,int h,bool selected)
{
    for (int i=0;i<h;i++) {
        int t=i*80/h;
        unsigned c=selected?LCD_RGBPACK(100-t,181-t,248-t*3/4):
                            LCD_RGBPACK(255-t*3/4,255-t*2/3,255-t*3/5);
        rb->lcd_set_foreground(c);
        rb->lcd_hline(x,x+width-1,y+i);
    }
}
static void frame(const char *title,int round,int score)
{
    char status[40];
    rb->lcd_setfont(FONT_UI);
    rb->lcd_set_background(WHITE);
    rb->lcd_clear_display();
    stripe(0,0,320,26,false);
    text_at(160,4,title,INK);
    rb->snprintf(status,sizeof(status),"%d of 10                  Score  %d",round,score);
    text_at(160,36,status,GREY);
}
static int key(void)
{
    rb->lcd_update();
    while (true) {
        int k=rb->button_get(true);
        switch (k & ~BUTTON_REPEAT) {
        case BUTTON_MENU: return -1;
        case BUTTON_LEFT: return -2;
        case BUTTON_SCROLL_BACK: return 1;
        case BUTTON_SCROLL_FWD: return 2;
        case BUTTON_SELECT: if (k==BUTTON_SELECT) return 3; break;
        case BUTTON_RIGHT: if (k==BUTTON_RIGHT) return 3; break;
        default: if(rb->default_event_handler(k)==SYS_USB_CONNECTED) return -3;
        }
    }
}
static void begin(void)
{
    rb->lcd_set_backdrop(NULL);
    rb->lcd_setfont(FONT_UI);
    rb->srand(*rb->current_tick);
}
static int result(const char *title,int score)
{
    frame(title,10,score);
    text_at(160,90,score==10?"Perfect score!":"Round complete",INK);
    stripe(0,138,320,28,true);
    text_at(160,143,"Play Again",WHITE);
    text_at(160,206,"Menu to exit",GREY);
    int k;
    do k=key(); while(k>0 && k!=3);
    return k;
}
