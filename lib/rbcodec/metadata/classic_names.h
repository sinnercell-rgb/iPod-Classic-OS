/* SPDX-License-Identifier: GPL-2.0-or-later
 * Fixed 512-byte records built by ClassicNames.pl. No shared scratch state.
 * Only consult the map for Apple-managed paths with missing fields. */
static bool classic_blank(const char *s)
{
    if (!s) return true;
    while (*s && (unsigned char)*s <= ' ') ++s;
    return !*s;
}

static void classic_names(struct mp3entry *id3, const char *path, int audio_fd)
{
    static const char prefix[] = "/ipod_control/music/";
    /* The scanner and player can qualify a file with a volume prefix.
     * Hash the same Apple-relative path as ClassicNames.pl. Only change
     * our local pointer. The original path is still used for playback.
     * Match a complete component and retain the Fxx folder and extension. */
    const char *apple = NULL;
    for (const char *p = path; (p = strchr(p, '/')) != NULL; ++p) {
        if (!strncasecmp(p, prefix, sizeof(prefix)-1)) {
            if (apple) return; /* ambiguous nested library */
            apple = p;
        }
    }
    if (!apple) return;
    path = apple;
    const char *leaf = strrchr(path, '/')+1;
    const char *dot = strrchr(leaf, '.');
    bool title = classic_blank(id3->title) ||
        (dot && dot-leaf == 4 && (!strcasecmp(id3->title, leaf) ||
         (strlen(id3->title)==4 && !strncasecmp(id3->title,leaf,4))));
    bool artist = classic_blank(id3->artist), album = classic_blank(id3->album);
    if (!title && !artist && !album && !classic_blank(id3->albumartist)) return;
    unsigned int hash = 5381;
    size_t i;
    for (i=0; path[i]; ++i) {
        unsigned char c = path[i];
        if (i>=99 || c>=128) return;
        hash = hash*33u + (c>='A' && c<='Z' ? c+32 : c);
    }
    int fd = open("/.rockbox/classic-names.bin", O_RDONLY);
    if (fd<0) return;
    off_t bytes = filesize(fd);
    if (bytes>0 && bytes<=512*262144 && !(bytes%512)) {
        unsigned int slots = bytes/512;
        for (unsigned int n=0; n<32 && n<slots; ++n) {
            unsigned char hdr[112];
            off_t offset = ((hash%slots+n)%slots)*512;
            if (lseek(fd,offset,SEEK_SET)!=offset ||
                read(fd,hdr,sizeof(hdr))!=sizeof(hdr) ||
                memcmp(hdr,"COS6NAM2",8) || hdr[111]) break;
            if (strcasecmp(path,(const char*)hdr+12)) continue;
            uint32_t size = (uint32_t)hdr[8] | (uint32_t)hdr[9]<<8 |
                            (uint32_t)hdr[10]<<16 | (uint32_t)hdr[11]<<24;
            if (size && (uint32_t)filesize(audio_fd)!=size) break;
#define READ_NAME(field) (read(fd,id3->field,sizeof(id3->field)) == sizeof(id3->field) && !id3->field[sizeof(id3->field)-1])
            if (!READ_NAME(apple_title) || !READ_NAME(apple_artist) ||
                !READ_NAME(apple_album)) break;
#undef READ_NAME
            if (title && id3->apple_title[0]) id3->title=id3->apple_title;
            if (artist && id3->apple_artist[0]) id3->artist=id3->apple_artist;
            if (album && id3->apple_album[0]) id3->album=id3->apple_album;
            if (classic_blank(id3->albumartist)) {
                size_t used = strlen(id3->apple_artist)+1;
                id3->albumartist = used < sizeof(id3->apple_artist) && id3->apple_artist[used]
                    ? id3->apple_artist+used : id3->artist;
            }
            break;
        }
    }
    close(fd);
}
