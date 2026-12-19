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
    case rushHour
    case minesweeper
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

struct RoadmapGame: Identifiable {
    let id: String
    let title: String
    let detail: String
    let category: GameCategory
}

enum GameRegistry {
    static let playable: [PlayableGameInfo] = [
        PlayableGameInfo(
            id: .parita,
            code: "01",
            title: "PARITA",
            subtitle: "Trova il bit invertito su righe e colonne mod 2. Solo e 1vs1 sullo stesso telefono.",
            category: .classici,
            tags: ["SOLO", "1VS1", "MOD 2"]
        ),
        PlayableGameInfo(
            id: .lightsOut,
            code: "02",
            title: "LIGHTS OUT",
            subtitle: "Spegni la griglia. Generatore e hint ottimi risolti con eliminazione gaussiana su GF(2).",
            category: .classici,
            tags: ["GF(2)", "HINT", "3x3-5x5"]
        ),
        PlayableGameInfo(
            id: .rushHour,
            code: "03",
            title: "RUSH HOUR",
            subtitle: "Libera l'auto rossa sul 6x6. Solver BFS calcola difficoltà, mosse minime e hint.",
            category: .spaziali,
            tags: ["BFS", "6x6", "GENERA"]
        ),
        PlayableGameInfo(
            id: .minesweeper,
            code: "04",
            title: "CAMPO MINATO",
            subtitle: "Modalità senza indovinare garantita dal solver a vincoli con spiegazione del hint.",
            category: .logica,
            tags: ["NO-GUESS", "HINT", "7-11"]
        ),
        PlayableGameInfo(
            id: .chess,
            code: "05",
            title: "SCACCHI + TUTOR",
            subtitle: "Classico, Chess960, Collina, 3-Scacchi, Atomic. CPU locale e tutor tattico in italiano.",
            category: .scacchi,
            tags: ["5 VARIANTI", "AI", "TUTOR"]
        )
    ]

    static let roadmap: [RoadmapGame] = [
        RoadmapGame(id: "sudoku", title: "SUDOKU VARIANTI", detail: "Killer, diagonale, non-consecutivo", category: .classici),
        RoadmapGame(id: "nonogram", title: "NONOGRAM / PICROSS", detail: "Griglie pixel art con line solver", category: .classici),
        RoadmapGame(id: "2048", title: "2048 TWIST", detail: "Griglie rettangolari e regole fusione", category: .classici),
        RoadmapGame(id: "sokoban", title: "SOKOBAN", detail: "Generazione inversa + solver A*", category: .spaziali),
        RoadmapGame(id: "flow", title: "FLOW FREE", detail: "Percorsi senza incroci", category: .spaziali),
        RoadmapGame(id: "pipes", title: "PIPE / TUBI", detail: "Spanning tree da ricollegare", category: .spaziali),
        RoadmapGame(id: "mastermind", title: "MASTERMIND", detail: "Numeri, colori o simboli", category: .logica),
        RoadmapGame(id: "knights", title: "KNIGHTS & KNAVES", detail: "Mini SAT solver procedurale", category: .logica),
        RoadmapGame(id: "futoshiki", title: "FUTOSHIKI", detail: "Disuguaglianze riga/colonna", category: .logica),
        RoadmapGame(id: "kakuro", title: "KAKURO", detail: "Somme incrociate", category: .logica),
        RoadmapGame(id: "hashi", title: "HASHIWOKAKERO", detail: "Ponti tra isole numerate", category: .logica),
        RoadmapGame(id: "circuits", title: "CIRCUITI LOGICI", detail: "Porte AND / OR / NOT / XOR", category: .originali),
        RoadmapGame(id: "gol", title: "GAME OF LIFE INVERSO", detail: "Piazza celle per target a N step", category: .originali),
        RoadmapGame(id: "lightbot", title: "PROGRAMMAZIONE VISIVA", detail: "Robot con loop e condizioni", category: .originali)
    ]
}

final class StatsStore: ObservableObject {
    @Published private(set) var wins: [String: Int]
    private let defaults = UserDefaults.standard
    private let key = "puzzlehub.wins.v1"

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
