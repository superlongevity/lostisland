typedef struct { int kind; NSString *it, *en; } News;
static const News updates[] = {
    { 1, @"Verifica aggiornamenti mostra solo le novità, pulite", @"Check for Updates shows just the changes, cleanly" },
};
#define NEWS_N ((int)(sizeof updates / sizeof *updates))
