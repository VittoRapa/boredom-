# boredom// (iOS — SwiftUI + Brutalist Liquid Glass)

Raccolta iOS **100% offline** in stile **brutalist + liquid glass**, fluida e personalizzabile con palette chiare/scure e colori accento, costruita con **SwiftUI nativo** e **XcodeGen** (`project.yml`). Si compila in `Boredom-unsigned.ipa` direttamente su GitHub Actions senza Mac.

## Funzionalità UI

- **Nome e logo:** `boredom//` con logo geometrico `//` (brutalist + vetro vermiglio) e icona app `1024x1024` opaca.
- **Brutalist + Liquid Glass:** pannelli con `.thinMaterial` / `.ultraThinMaterial`, riflesso speculare su bordo interno e cornice brutalist netta (`2pt`), sopra un backdrop statico a costo quasi zero (niente loop di animazioni).
- **Personalizzazione colori (`[TEMI]`):**
  - 6 palette base: `CARTA`, `GESSO`, `MATCHA` (chiare) e `OSSIDIANA`, `NOTTE`, `AMBRA` (scure).
  - 8 colori accento combinabili (`VERMIGLIO`, `COBALTO`, `SMERALDO`, `AMBRA`, `FUCSIA`, `CIANO`, `VIOLA`, `GRAFITE`).
  - Controllo intensità vetro (`OFF`, `LIEVE`, `FORTE`).
  - Controllo fluidità (`OFF / ISTANTANEE`, `MINIME`).
  - Salvataggio locale in `UserDefaults`.
- **100% offline:** nessuna chiamata di rete, nessun font remoto, nessun tracking o SDK esterno.

## Giochi inclusi (v1.0)

1. **Parita** — `SOLO` e `1VS1` con schermata coperta "PASSA IL TELEFONO", griglie `4x4 / 6x6 / 8x8` (+ parità `P`), conteggio `N mod 2`.
2. **Lights Out (GF(2))** — `3x3 / 4x4 / 5x5`, eliminazione gaussiana RREF su `UInt64`, rango/nullspace, soluzione ottima e `HINT`.
3. **Rush Hour (BFS)** — 8 livelli verificati BFS (4–22 mosse minime), generatore BFS procedurale e `HINT` ottimo.
4. **Campo Minato (No-Guess)** — `7x7 / 9x9 / 11x11` con solver a propagazione vincoli e riduzione sottoinsiemi, `HINT` con spiegazione in italiano.
5. **Scacchi + Varianti + Tutor** — `Classico`, `Chess960`, `Re della Collina`, `3-Scacchi`, `Atomic`, `VS CPU` (3 livelli alpha-beta) e `1VS1`, tutor live e `CONSIGLIA` in italiano.

## Come compilare `Boredom-unsigned.ipa` su GitHub Actions

Nota sui minuti gratuiti:
- Repository **pubblico**: runner macOS gratuiti illimitati.
- Repository **privato**: 2.000 minuti/mese gratuiti, ma macOS scala 10× (~200 minuti macOS/mese gratis).

### Passaggi

1. Crea un nuovo repository vuoto su GitHub (es. `boredom-ios`).
2. Da PowerShell:

```powershell
cd c:\Users\paolo\Documents\puzzle-hub
git init -b main
git add .
git commit -m "Initial boredom// iOS app"
git remote add origin https://github.com/VittoRapa/boredom-.git
git push -u origin main
```

3. Apri **Actions** su GitHub: parte **Build iOS IPA (unsigned)** (anche avviabile da **Run workflow**).
4. Scarica l'artifact `Boredom-unsigned-ipa` ed estrai `Boredom-unsigned.ipa`.
5. Installa su iPhone con **Sideloadly**, **AltStore** o **SideStore** usando un Apple ID gratuito (firma 7 giorni). Su iPhone attiva *Impostazioni > Privacy e sicurezza > Modalità sviluppatore*.
