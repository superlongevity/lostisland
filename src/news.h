typedef struct { int kind; NSString *it, *en; } News;
static const News updates[] = {
    { 0, @"Barra di scaricamento negli aggiornamenti", @"Progress bar while an update downloads" },
    { 2, @"Chiudendo calcolatrice e QR code torna l’isola", @"Closing Calculator or QR code reopens the island" },
    { 2, @"Nella calcolatrice la × è a destra, con più spazio", @"The × in Calculator is on the right, with more room" },
};
#define NEWS_N ((int)(sizeof updates / sizeof *updates))
