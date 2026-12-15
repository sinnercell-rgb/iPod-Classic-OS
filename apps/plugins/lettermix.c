/* SPDX-License-Identifier: GPL-2.0-or-later */
#include "classic_game.h"
static const char *const cards[][2]={
    {"PIANO","Black and white keys"},{"RADIO","Tune in"},{"VINYL","A record material"},
    {"DRUMS","Play with sticks"},{"STAGE","Where a band performs"},{"DANCE","Move to the beat"},
    {"VOICE","A singer's instrument"},{"FLUTE","A wind instrument"},{"BLUES","A soulful genre"},
    {"ALBUM","A collection of songs"},{"TRACK","One song on a record"},{"CHOIR","Group of singers"},
    {"SOUND","What you hear"},{"BEATS","Rhythmic pulses"},{"TEMPO","Speed of a song"},
    {"CHORD","Notes played together"},{"OPERA","Drama sung on stage"},{"BANDS","Groups of musicians"},
    {"TUNER","Find the right pitch"},{"SCORE","Written music"}
};
enum plugin_status plugin_start(const void *parameter)
{
    (void)parameter;
    begin();
    while(true) {
        int score=0,deck[ARRAYLEN(cards)];
        for(int i=0;i<(int)ARRAYLEN(cards);i++) deck[i]=i;
        for(int round=0;round<10;round++) {
            int j=round+rb->rand()%(ARRAYLEN(cards)-round),idx=deck[j];
            deck[j]=deck[round];
            const char *word=cards[idx][0];
            int order[5]={0,1,2,3,4},history[5],n=0,sel=0;
            bool used[5]={false},miss=false,retried=false;
            char guess[6]="_____";
            for(int i=4;i>0;i--) {
                int p=rb->rand()%i,t=order[i];order[i]=order[p];order[p]=t;
            }
            while(true) {
                frame("Letter Mix",round+1,score);
                text_at(160,69,cards[idx][1],INK);
                for(int i=0;i<5;i++){
                    int x=54+53*i;
                    char a[2]={guess[i],0},b[2]={word[order[i]],0};
                    text_at(x,108,a,BLUE);
                    if(i==sel && n<5) stripe(x-22,144,44,32,true);
                    if(!used[i]) text_at(x,151,b,i==sel?WHITE:INK);
                }
                text_at(160,205,n==5?(miss?"Try again   Press Select":"Correct!   Press Select"):
                            "Select letter    Left to undo",GREY);
                int k=key();
                if(k==-3) return PLUGIN_USB_CONNECTED;
                if(k==-1) return PLUGIN_OK;
                if(n==5) {
                    if(k!=3) continue;
                    if(!miss) break;
                    while(n) { --n; used[history[n]]=false; guess[n]='_'; }
                    sel=0; miss=false; retried=true; continue;
                }
                if(k==-2) {
                    if(n) { --n; sel=history[n];used[sel]=false;guess[n]='_'; }
                    continue;
                }
                if(k==3) {
                    used[sel]=true;history[n]=sel;guess[n++]=word[order[sel]];
                    if(n==5) {
                        miss=rb->strcmp(word,guess)!=0;
                        if(!miss && !retried) score++;
                        continue;
                    }
                }
                do sel=(sel+(k==1?4:1))%5; while(used[sel]);
            }
        }
        int k=result("Letter Mix",score);
        if(k<0) return k==-3?PLUGIN_USB_CONNECTED:PLUGIN_OK;
    }
}
