import Foundation
import Combine

enum GameCategory: String, CaseIterable, Identifiable {
    case all = "TUTTI"
    case classici = "CLASSICI"
    case spaziali = "SPAZIALI"
    case logica = "LOGICA"
    case originali = "ORIGINALI"
    case scacchi = "SCACCHI"

    var id: String { rawValue }
}

enum PlayableGameID: String, CaseIterable, Identifiable, Hashable {
    case parita
    case lightsOut
    case sudoku
    case nonogram
    case game2048
    case sokoban
    case rushHour
    case flowFree
    case pipes
    case mastermind
    case knights
    case minesweeper
    case futoshiki
    case kakuro
    case hashi
    case circuits
    case gameOfLife
    case lightbot
    case chess

    var id: String { rawValue }
}

struct PlayableGameInfo: Identifiable {
    let id: PlayableGameID
    let code: String
    let title: String
    let subtitle: String
    let category: GameCategory
    let tags: [String]
}

enum GameRegistry {
    static let playable: [PlayableGameInfo] = [
        // Classici
        PlayableGameInfo(
            id: .parita, code: "01", title: "PARITA",
            subtitle: "Trova il bit invertito mod 2. Solo e 1vs1 sullo stesso telefono.",
            category: .classici, tags: ["SOLO", "1VS1", "MOD 2"]
        ),
        PlayableGameInfo(
            id: .lightsOut, code: "02", title: "LIGHTS OUT",
            subtitle: "Eliminazione gaussiana su GF(2), rango/nullspace e hint ottimo.",
            category: .classici, tags: ["GF(2)", "HINT", "3x3-5x5"]
        ),
        PlayableGameInfo(
            id: .sudoku, code: "03", title: "SUDOKU VARIANTI",
            subtitle: "Classico, Diagonale, Non-consecutivo e Killer con note e hint.",
            category: .classici, tags: ["4 VARIANTI", "NOTE", "MRV"]
        ),
        PlayableGameInfo(
            id: .nonogram, code: "04", title: "NONOGRAM / PICROSS",
            subtitle: "Rivela figure pixel art o genera griglie casuali con indizi riga/colonna.",
            category: .classici, tags: ["PICROSS", "5-7", "RANDOM"]
        ),
        PlayableGameInfo(
            id: .game2048, code: "05", title: "2048 TWIST",
            subtitle: "Classico 4×4, griglia rettangolare 3×5 e modalità Fibonacci.",
            category: .classici, tags: ["4x4", "3x5", "FIBONACCI"]
        ),

        // Spaziali
        PlayableGameInfo(
            id: .sokoban, code: "06", title: "SOKOBAN",
            subtitle: "8 livelli verificati BFS più generatore inverso garantito risolvibile.",
            category: .spaziali, tags: ["BFS", "8 LVL", "GENERA"]
        ),
        PlayableGameInfo(
            id: .rushHour, code: "07", title: "RUSH HOUR",
            subtitle: "Libera l'auto rossa sul 6×6. Solver BFS per difficoltà e hint ottimi.",
            category: .spaziali, tags: ["BFS", "6x6", "GENERA"]
        ),
        PlayableGameInfo(
            id: .flowFree, code: "08", title: "FLOW FREE",
            subtitle: "8 schemi full-grid (5×5–7×7): collega le coppie senza incrociare.",
            category: .spaziali, tags: ["5-7", "DRAG", "HINT"]
        ),
        PlayableGameInfo(
            id: .pipes, code: "09", title: "PIPE / TUBI",
            subtitle: "Spanning tree causale da ricollegare alla sorgente centrale.",
            category: .spaziali, tags: ["TREE", "4-6", "FLOW"]
        ),

        // Logica pura
        PlayableGameInfo(
            id: .mastermind, code: "10", title: "MASTERMIND",
            subtitle: "Deduzione del codice in modalità Colori, Numeri o Simboli.",
            category: .logica, tags: ["COLORI", "NUMERI", "SIMBOLI"]
        ),
        PlayableGameInfo(
            id: .knights, code: "11", title: "KNIGHTS & KNAVES",
            subtitle: "Enigmi procedurali con mini SAT solver a soluzione unica garantita.",
            category: .logica, tags: ["SAT", "3-5", "LOGICA"]
        ),
        PlayableGameInfo(
            id: .minesweeper, code: "12", title: "CAMPO MINATO",
            subtitle: "Modalità senza indovinare garantita dal solver con spiegazione del hint.",
            category: .logica, tags: ["NO-GUESS", "HINT", "7-11"]
        ),
        PlayableGameInfo(
            id: .futoshiki, code: "13", title: "FUTOSHIKI",
            subtitle: "Griglie latine 4×4 e 5×5 con vincoli di disuguaglianza < > ∧ ∨.",
            category: .logica, tags: ["4x4", "5x5", "VINCOLI"]
        ),
        PlayableGameInfo(
            id: .kakuro, code: "14", title: "KAKURO",
            subtitle: "Somme incrociate 1–9 senza ripetizioni generate da backtracking.",
            category: .logica, tags: ["5x5", "6x6", "SOMME"]
        ),
        PlayableGameInfo(
            id: .hashi, code: "15", title: "HASHIWOKAKERO",
            subtitle: "Collega le isole con 1 o 2 ponti senza incroci in un unico grafo.",
            category: .logica, tags: ["GRAFI", "5-6", "PONTI"]
        ),

        // Originali
        PlayableGameInfo(
            id: .circuits, code: "16", title: "CIRCUITI LOGICI",
            subtitle: "8 sfide DAG con porte AND/OR/XOR/NAND/NOR/NOT e tabella di verità live.",
            category: .originali, tags: ["AND/OR", "XOR", "8 LVL"]
        ),
        PlayableGameInfo(
            id: .gameOfLife, code: "17", title: "GAME OF LIFE",
            subtitle: "Automa inverso (B3/S23): piazza le celle per ottenere il target a N step.",
            category: .originali, tags: ["B3/S23", "1-3 STEP", "INVERSO"]
        ),
        PlayableGameInfo(
            id: .lightbot, code: "18", title: "LIGHTBOT CODICE",
            subtitle: "Programma il robot con procedura P1 e condizioni SE MURO / SE LUCE.",
            category: .originali, tags: ["PROC P1", "IF", "7 LVL"]
        ),

        // Scacchi
        PlayableGameInfo(
            id: .chess, code: "19", title: "SCACCHI + TUTOR",
            subtitle: "Classico, Chess960, Collina, 3-Scacchi, Atomic. CPU e tutor in italiano.",
            category: .scacchi, tags: ["5 VARIANTI", "AI", "TUTOR"]
        )
    ]
}

final class StatsStore: ObservableObject {
    @Published private(set) var wins: [String: Int]
    private let defaults = UserDefaults.standard
    private let key = "boredom.wins.v1"

    init() {
        if let saved = defaults.dictionary(forKey: key) as? [String: Int] {
            self.wins = saved
        } else {
            self.wins = [:]
        }
    }

    func winCount(for id: PlayableGameID) -> Int {
        wins[id.rawValue, default: 0]
    }

    var totalWins: Int {
        wins.values.reduce(0, +)
    }

    func recordWin(for id: PlayableGameID) {
        wins[id.rawValue, default: 0] += 1
        defaults.set(wins, forKey: key)
    }
}
