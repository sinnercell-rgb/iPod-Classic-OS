/* SPDX-License-Identifier: GPL-2.0-or-later
 * Offline forecast for Classic OS. Read a complete Mac snapshot on entry. */
#include "plugin.h"
#define NAVY LCD_RGBPACK(19,45,77)
#define GREY LCD_RGBPACK(71,90,111)
#define WHITE LCD_RGBPACK(255,255,255)
static char lines[9][64];

static void center(int y, const char *s, unsigned color)
{
    int w,h;
    rb->lcd_getstringsize(s,&w,&h);
    rb->lcd_set_foreground(color);
    rb->lcd_set_drawmode(DRMODE_FG);
    rb->lcd_putsxy(MAX(0,(LCD_WIDTH-w)/2),y,s);
    rb->lcd_set_drawmode(DRMODE_SOLID);
}

static bool load_weather(void)
{
    int fd=rb->open(ROCKBOX_DIR "/athens-weather.txt",O_RDONLY);
    if(fd<0) return false;
    bool ok=true;
    for(int i=0;i<9;i++)
        if(rb->read_line(fd,lines[i],sizeof(lines[i]))<=0 || !lines[i][0])
        {ok=false;break;}
    rb->close(fd);
    return ok && !rb->strcmp(lines[0],"CLASSIC-ATHENS-1");
}

enum plugin_status plugin_start(const void *p)
{
    (void)p;
    rb->lcd_set_backdrop(NULL);
    rb->lcd_setfont(FONT_UI);
    rb->lcd_set_background(WHITE);
    rb->lcd_clear_display();
    for(int y=0;y<26;y++){
        int g=255-y*2;
        rb->lcd_set_foreground(LCD_RGBPACK(g,g,g));
        rb->lcd_hline(0,319,y);
    }
    center(4,"Weather",NAVY);
    for(int y=0;y<60;y++){
        rb->lcd_set_foreground(LCD_RGBPACK(60-y/2,147-y,228-y));
        rb->lcd_hline(0,319,26+y);
    }
    center(33,"Athens, Greece",WHITE);
    if(load_weather()){
        center(57,lines[2],WHITE);
        center(91,lines[1],GREY);
        for(int i=0;i<5;i++){
            rb->lcd_set_foreground(LCD_RGBPACK(219,226,235));
            rb->lcd_hline(10,309,111+21*i);
            center(113+21*i,lines[3+i],NAVY);
        }
        center(219,lines[8],GREY);
    }else{
        center(57,"No forecast saved",WHITE);
        center(112,"Connect your iPod to your Mac.",NAVY);
        center(141,"Run Sync Weather.command",NAVY);
        center(164,"then eject and reopen Weather.",NAVY);
        center(211,"Menu to return",GREY);
    }
    rb->lcd_update();
    while(true){
        int button=rb->button_get(true);
        if(button==BUTTON_MENU || button==BUTTON_LEFT) return PLUGIN_OK;
        if(rb->default_event_handler(button)==SYS_USB_CONNECTED)
            return PLUGIN_USB_CONNECTED;
    }
}
