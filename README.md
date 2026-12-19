# boredom// (iOS — SwiftUI + Brutalist Liquid Glass)

Raccolta iOS **100% offline** con **19 giochi completi**, stile **brutalist + liquid glass**, temi chiari/scuri personalizzabili, logo e icona custom `boredom//`, compilata in `Boredom-unsigned.ipa` su GitHub Actions senza Mac.

## Tutti i 19 giochi inclusi

- **Classici:** Parita (Solo + 1vs1), Lights Out (GF(2) RREF), Sudoku Varianti (Classico, Diagonale, Non-consecutivo, Killer), Nonogram / Picross, 2048 Twist (4×4, 3×5, Fibonacci).
- **Spaziali:** Sokoban (8 livelli BFS + generatore inverso), Rush Hour (8 livelli BFS + generatore BFS), Flow Free (8 livelli full-grid), Pipe / Tubi (spanning tree).
- **Logica pura:** Mastermind (Colori, Numeri, Simboli), Knights & Knaves (mini SAT solver), Campo Minato (no-guess + hint spiegati), Futoshiki, Kakuro, Hashiwokakero.
- **Originali:** Circuiti Logici (8 sfide DAG + tabella verità), Game of Life inverso (B3/S23), Lightbot Codice (P1 + condizioni IF).
- **Scacchi:** Classico, Chess960, Re della Collina, 3-Scacchi, Atomic — VS CPU (alpha-beta) e 1vs1 con tutor didattico in italiano.

## Personalizzazione & Offline

- Menu `[TEMI]` nell'Hub: 6 palette base (`CARTA`, `GESSO`, `MATCHA`, `OSSIDIANA`, `NOTTE`, `AMBRA`), 8 colori accento, intensità vetro (`OFF`, `LIEVE`, `FORTE`), fluidità (`OFF / ISTANTANEE`, `MINIME`).
- 100% offline: nessuna chiamata di rete, nessun font remoto, nessun tracking.

## Compilazione `.ipa` su GitHub Actions

1. Ogni push su `main` di [VittoRapa/boredom-](https://github.com/VittoRapa/boredom-) avvia **Build iOS IPA (unsigned)** (oppure **Run workflow** dal tab **Actions**).
2. A spunta verde, scarica `Boredom-unsigned-ipa` dagli **Artifacts** ed estrai `Boredom-unsigned.ipa`.
3. Installa su iPhone con **Sideloadly**, **AltStore** o **SideStore** (Apple ID gratuito, firma 7 giorni). Su iPhone attiva *Impostazioni > Privacy e sicurezza > Modalità sviluppatore*.
