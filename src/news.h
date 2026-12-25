typedef struct { int kind; NSString *it, *en; } News;
static const News updates[] = {
    { 2, @"Un clic sulla batteria mostra quanto manca", @"Click the battery to see the time left" },
    { 2, @"Puoi spostare o togliere anche la batteria", @"You can move or remove the battery too" },
    { 2, @"Chiudendo la bottiglia torna l’isola", @"Closing the bottle reopens the island" },
};
#define NEWS_N ((int)(sizeof updates / sizeof *updates))
