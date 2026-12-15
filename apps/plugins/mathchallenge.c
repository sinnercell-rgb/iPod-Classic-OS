/* SPDX-License-Identifier: GPL-2.0-or-later */
#include "classic_game.h"
enum plugin_status plugin_start(const void *parameter)
{
    (void)parameter;
    begin();
    while(true) {
        int score=0;
        for(int round=1;round<=10;round++) {
            int a=2+rb->rand()%11,b=2+rb->rand()%10;
            int op=rb->rand()%3;
            if(op==1) a+=b;
            int answer=op==0?a+b:op==1?a-b:a*b;
            int correct=rb->rand()%4,sel=0;
            if(correct>answer) correct=answer;
            char s[48];
            bool done=false;
            while(true) {
                frame("Math Challenge",round,score);
                rb->snprintf(s,sizeof(s),"%d  %c  %d  =  ?",a,"+-x"[op],b);
                text_at(160,63,s,INK);
                for(int i=0;i<4;i++) {
                    int y=90+26*i;
                    bool highlight=i==(done?correct:sel);
                    if(highlight) stripe(0,y,320,26,true);
                    rb->snprintf(s,sizeof(s),"%d",answer+i-correct);
                    text_at(160,y+4,s,highlight?WHITE:INK);
                }
                text_at(160,207,!done?"Select an answer":sel==correct?
                    "Correct!   Select to continue":"Answer shown   Select for next",GREY);
                int k=key();
                if(k<0) return k==-3?PLUGIN_USB_CONNECTED:PLUGIN_OK;
                if(k==3) {
                    if(done) break;
                    done=true;
                    if(sel==correct) score++;
                } else if(!done) sel=(sel+(k==1?3:1))%4;
            }
        }
        int k=result("Math Challenge",score);
        if(k<0) return k==-3?PLUGIN_USB_CONNECTED:PLUGIN_OK;
    }
}
