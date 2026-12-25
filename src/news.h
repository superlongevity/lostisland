typedef struct { int kind; NSString *it, *en; } News;
static const News updates[] = {
    { 0, @"Istruzioni di installazione dentro il DMG", @"Installation steps inside the DMG" },
    { 0, @"Licenza MIT: il codice è aperto a tutti", @"MIT license: the code is open to everyone" },
};
#define NEWS_N ((int)(sizeof updates / sizeof *updates))
