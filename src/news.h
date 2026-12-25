typedef struct { int kind; NSString *it, *en; } News;
static const News updates[] = {
    { 0, @"Screenshot di una parte o di una finestra", @"Screenshots of an area or a window" },
    { 0, @"Screenshot tra 5 secondi, per i menu aperti", @"Screenshot in 5 seconds, for open menus" },
    { 1, @"Le onde sotto i file non vengono più tagliate", @"Waves under your files are no longer cut off" },
};
#define NEWS_N ((int)(sizeof updates / sizeof *updates))
