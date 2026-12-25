typedef struct { int kind; NSString *it, *en; } News;
static const News updates[] = {
    { 0, @"Design: colori, palette, scala e Lorem ipsum", @"Design: colors, palette, type scale, Lorem ipsum" },
    { 0, @"CMYK con profilo FOGRA39", @"CMYK with the FOGRA39 profile" },
    { 0, @"Contagocce per i colori dello schermo", @"Dropper for any color on the screen" },
    { 1, @"Permessi uno alla volta, con un solo riavvio", @"Permissions one at a time, with a single restart" },
    { 2, @"Si avvia da sola all’accensione, se la installi ora", @"New installs open at login by default" },
    { 2, @"Con il timer attivo il sole tramonta sul mare", @"While the timer runs, the sun sets over the sea" },
    { 2, @"Dietro al QR code ci sono il mare e le bolle", @"Sea and bubbles behind the QR code" },
};
#define NEWS_N ((int)(sizeof updates / sizeof *updates))
