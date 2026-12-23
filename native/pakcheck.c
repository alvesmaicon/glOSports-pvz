// What a main.pak is, from its index alone: PopCap's magic, then an entry per file (flags, name, size, time) up to
// a 0x80, then the files, all of it XORed with 0xF7. Prints ok, cut (the file is shorter than its index says),
// old (a release before the GOTY Edition, which has no achievements) or other (not a PopCap file).
//   pakcheck <main.pak>
#include <stdio.h>
#include <string.h>

static FILE *f;

static int byte(void)
{
    int c = fgetc(f);
    return c == EOF ? -1 : c ^ 0xF7;
}

static int word(unsigned *v)
{
    *v = 0;
    for (int i = 0; i < 4; i++) {
        int c = byte();
        if (c < 0)
            return 0;
        *v |= (unsigned)c << (8 * i);
    }
    return 1;
}

static const char *check(void)
{
    unsigned magic, version, size, time;
    unsigned long long total = 0;
    int flags, goty = 0;
    if (!word(&magic) || magic != 0xBAC04AC0)
        return "other";
    if (!word(&version))
        return "cut";
    while ((flags = byte()) != 0x80) {
        char name[256];
        int n = flags < 0 ? -1 : byte();
        if (n < 0)
            return "cut";
        for (int i = 0; i < n; i++)
            name[i] = (char)byte();
        name[n] = 0;
        if (!word(&size) || !word(&time) || !word(&time))
            return "cut";
        total += size;
        goty |= strstr(name, "chievement") != NULL;
    }
    total += ftell(f);
    fseek(f, 0, SEEK_END);
    return (unsigned long long)ftell(f) < total ? "cut" : goty ? "ok" : "old";
}

int main(int argc, char **argv)
{
    f = argc > 1 ? fopen(argv[1], "rb") : NULL;
    puts(f ? check() : "other");
    return 0;
}
