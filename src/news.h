typedef struct { int kind; NSString *it, *en; } News;
static const News updates[] = {
    { 0, @"I file appoggiati galleggiano dentro le bolle", @"Files you keep now float inside bubbles" },
    { 0, @"Le foto appoggiate mostrano l’anteprima", @"Photos you keep show a preview" },
    { 2, @"L’isola si allarga solo quanto serve ai file", @"The island only grows as wide as your files need" },
    { 0, @"Copia di sicurezza delle preferenze", @"Backup of your preferences" },
};
#define NEWS_N ((int)(sizeof updates / sizeof *updates))
