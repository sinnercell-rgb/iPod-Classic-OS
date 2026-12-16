/* Host-side regression test. Compile with -DREADER='"..."' for an older header. */
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <strings.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#include <assert.h>
struct mp3entry {
    char *title,*artist,*album,*albumartist;
    char apple_title[176],apple_artist[96],apple_album[128];
};
static off_t filesize(int fd) {
    struct stat st;
    assert(fstat(fd,&st)==0);
    return st.st_size;
}
static const char *map;
static int map_open(const char *p,int flags) {
    assert(!strcmp(p,"/.rockbox/classic-names.bin") && flags==O_RDONLY);
    return open(map,flags);
}
#define open map_open
#ifndef READER
#define READER "../lib/rbcodec/metadata/classic_names.h"
#endif
#include READER
#undef open
int main(int argc,char **argv) {
    assert(argc==3);
    map=argv[1];
    int fd=open(argv[2],O_RDONLY);
    assert(fd>=0);
    const char *paths[]={"/iPod_Control/Music/F40/XUHZ.m4a","/<HDD0>/iPod_Control/Music/F40/XUHZ.m4a",
        "//ipod_control/music/f40/xuhz.M4A","/Volumes/IPOD/iPod_Control/Music/F40/XUHZ.m4a",
        "/iPod_Control/Music/F41/XUHZ.m4a","/other/iPod_Control/Music/F40/XUHZ.mp3",
        "/FakeiPod_Control/Music/F40/XUHZ.m4a","/iPod_Control/Music/iPod_Control/Music/F40/XUHZ.m4a"};
    int fail=0;
    for(int i=0;i<8;i++){
        struct mp3entry id={.title=i==2?"XUHZ":i==3?"XUHZ.m4a":NULL};
        classic_names(&id,paths[i],fd);
        printf("%s -> %s\n",paths[i],id.title?id.title:"(none)");
        if(i<4 ? (!id.title || strcmp(id.title,"Morning Tide")) : id.title!=NULL) fail++;
    }
    struct mp3entry tagged={.title="Original"};
    classic_names(&tagged,paths[1],fd);
    assert(!strcmp(tagged.title,"Original"));
    int wrong=open(argv[1],O_RDONLY);
    struct mp3entry blank={0};
    classic_names(&blank,paths[1],wrong);
    assert(!blank.title);
    close(wrong);close(fd);
    return fail;
}
