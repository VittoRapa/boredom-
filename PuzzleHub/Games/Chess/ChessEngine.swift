import Foundation

enum ChessColor: Int, Equatable, Hashable {
    case white = 0
    case black = 1

    var opposite: ChessColor { self == .white ? .black : .white }
    var nameIT: String { self == .white ? "Bianco" : "Nero" }
}

enum PieceKind: Int, Equatable, Hashable, CaseIterable {
    case pawn = 0
    case knight = 1
    case bishop = 2
    case rook = 3
    case queen = 4
    case king = 5

    var value: Int {
        switch self {
        case .pawn: return 100
        case .knight: return 320
        case .bishop: return 330
        case .rook: return 500
        case .queen: return 900
        case .king: return 20000
        }
    }

    var nameIT: String {
        switch self {
        case .pawn: return "Pedone"
        case .knight: return "Cavallo"
        case .bishop: return "Alfiere"
        case .rook: return "Torre"
        case .queen: return "Donna"
        case .king: return "Re"
        }
    }

    var letter: String {
        switch self {
        case .pawn: return ""
        case .knight: return "C"
        case .bishop: return "A"
        case .rook: return "T"
        case .queen: return "D"
        case .king: return "R"
        }
    }

    func symbol(for color: ChessColor) -> String {
        switch (color, self) {
        case (.white, .king): return "♔"
        case (.white, .queen): return "♕"
        case (.white, .rook): return "♖"
        case (.white, .bishop): return "♗"
        case (.white, .knight): return "♘"
        case (.white, .pawn): return "♙"
        case (.black, .king): return "♚"
        case (.black, .queen): return "♛"
        case (.black, .rook): return "♜"
        case (.black, .bishop): return "♝"
        case (.black, .knight): return "♞"
        case (.black, .pawn): return "♟"
        }
    }
}

struct ChessPiece: Equatable, Hashable {
    let color: ChessColor
    let kind: PieceKind
}

enum ChessVariant: String, CaseIterable, Identifiable, Hashable {
    case classic = "CLASSICO"
    case chess960 = "CHESS960"
    case kingOfTheHill = "COLLINA"
    case threeCheck = "3-SCACCHI"
    case atomic = "ATOMIC"

    var id: String { rawValue }

    var shortRule: String {
        switch self {
        case .classic: return "Regole classiche FIDE: scaccomatto, arrocco, en passant e promozione."
        case .chess960: return "Prima traversa casuale simmetrica: alfieri su colori opposti, Re tra le Torri."
        case .kingOfTheHill: return "Vinci anche portando il tuo Re al centro (d4, e4, d5 o e5)."
        case .threeCheck: return "Vinci dando 3 scacchi totali oppure con scaccomatto."
        case .atomic: return "Ogni cattura esplode 3x3 distruggendo tutti i pezzi non-pedone vicini. I Re non possono catturare."
        }
    }
}

enum ChessMode: String, CaseIterable, Identifiable {
    case vsCPU = "VS CPU"
    case passAndPlay = "1VS1"
    var id: String { rawValue }
}

enum ChessDifficulty: String, CaseIterable, Identifiable {
    case easy = "FACILE"
    case medium = "MEDIO"
    case strong = "FORTE"
    var id: String { rawValue }

    var depth: Int {
        switch self {
        case .easy: return 1
        case .medium: return 2
        case .strong: return 3
        }
    }
}

struct ChessMove: Equatable, Hashable {
    let from: Int
    let to: Int
    let promotion: PieceKind?
    let isCastleKingSide: Bool
    let isCastleQueenSide: Bool
    let isEnPassant: Bool

    init(
        from: Int,
        to: Int,
        promotion: PieceKind? = nil,
        isCastleKingSide: Bool = false,
        isCastleQueenSide: Bool = false,
        isEnPassant: Bool = false
    ) {
        self.from = from
        self.to = to
        self.promotion = promotion
        self.isCastleKingSide = isCastleKingSide
        self.isCastleQueenSide = isCastleQueenSide
        self.isEnPassant = isEnPassant
    }

    var isCastle: Bool { isCastleKingSide || isCastleQueenSide }
}

struct CastlingRights: Equatable, Hashable {
    var whiteKingSide: Bool
    var whiteQueenSide: Bool
    var blackKingSide: Bool
    var blackQueenSide: Bool
    var whiteKingStartCol: Int
    var blackKingStartCol: Int
    var whiteKingRookCol: Int
    var whiteQueenRookCol: Int
    var blackKingRookCol: Int
    var blackQueenRookCol: Int
}

enum ChessGameOutcome: Equatable {
    case ongoing
    case win(winner: ChessColor, reason: String)
    case draw(reason: String)
}

struct ChessPosition: Equatable {
    var board: [ChessPiece?]
    var sideToMove: ChessColor
    var variant: ChessVariant
    var castling: CastlingRights
    var enPassantSquare: Int?
    var halfMoveClock: Int
    var fullMoveNumber: Int
    var checksGivenByWhite: Int
    var checksGivenByBlack: Int

    static func squareName(_ sq: Int) -> String {
        let r = sq / 8
        let c = sq % 8
        let files = ["a", "b", "c", "d", "e", "f", "g", "h"]
        return "\(files[c])\(8 - r)"
    }

    static func row(_ sq: Int) -> Int { sq / 8 }
    static func col(_ sq: Int) -> Int { sq % 8 }
    static func square(row: Int, col: Int) -> Int { row * 8 + col }

    static func isCenter(_ sq: Int) -> Bool {
        let r = sq / 8
        let c = sq % 8
        return (r == 3 || r == 4) && (c == 3 || c == 4)
    }

    static func initial(variant: ChessVariant) -> ChessPosition {
        var board = [ChessPiece?](repeating: nil, count: 64)
        let backRank: [PieceKind]
        if variant == .chess960 {
            backRank = generate960BackRank()
        } else {
            backRank = [.rook, .knight, .bishop, .queen, .king, .bishop, .knight, .rook]
        }

        var kingCol = 4
        var qRookCol = 0
        var kRookCol = 7
        var rookCols: [Int] = []
        for (c, kind) in backRank.enumerated() {
            board[c] = ChessPiece(color: .black, kind: kind)
            board[8 + c] = ChessPiece(color: .black, kind: .pawn)
            board[48 + c] = ChessPiece(color: .white, kind: .pawn)
            board[56 + c] = ChessPiece(color: .white, kind: kind)
            if kind == .king { kingCol = c }
            if kind == .rook { rookCols.append(c) }
        }
        if rookCols.count == 2 {
            qRookCol = min(rookCols[0], rookCols[1])
            kRookCol = max(rookCols[0], rookCols[1])
        }

        let rights = CastlingRights(
            whiteKingSide: true,
            whiteQueenSide: true,
            blackKingSide: true,
            blackQueenSide: true,
            whiteKingStartCol: kingCol,
            blackKingStartCol: kingCol,
            whiteKingRookCol: kRookCol,
            whiteQueenRookCol: qRookCol,
            blackKingRookCol: kRookCol,
            blackQueenRookCol: qRookCol
        )

        return ChessPosition(
            board: board,
            sideToMove: .white,
            variant: variant,
            castling: rights,
            enPassantSquare: nil,
            halfMoveClock: 0,
            fullMoveNumber: 1,
            checksGivenByWhite: 0,
            checksGivenByBlack: 0
        )
    }

    private static func generate960BackRank() -> [PieceKind] {
        var rank = [PieceKind?](repeating: nil, count: 8)
        let darkSquares = [0, 2, 4, 6]
        let lightSquares = [1, 3, 5, 7]
        rank[darkSquares.randomElement()!] = .bishop
        rank[lightSquares.randomElement()!] = .bishop

        let emptyAfterBishops = (0..<8).filter { rank[$0] == nil }
        let qIdx = emptyAfterBishops.randomElement()!
        rank[qIdx] = .queen

        let emptyAfterQueen = (0..<8).filter { rank[$0] == nil }
        let n1 = emptyAfterQueen.randomElement()!
        rank[n1] = .knight

        let emptyAfterN1 = (0..<8).filter { rank[$0] == nil }
        let n2 = emptyAfterN1.randomElement()!
        rank[n2] = .knight

        let lastThree = (0..<8).filter { rank[$0] == nil }.sorted()
        rank[lastThree[0]] = .rook
        rank[lastThree[1]] = .king
        rank[lastThree[2]] = .rook

        return rank.compactMap { $0 }
    }

    func positionKey() -> String {
        var chars: [Character] = []
        chars.reserveCapacity(80)
        for p in board {
            if let p = p {
                let ch: Character
                switch p.kind {
                case .pawn: ch = p.color == .white ? "P" : "p"
                case .knight: ch = p.color == .white ? "N" : "n"
                case .bishop: ch = p.color == .white ? "B" : "b"
                case .rook: ch = p.color == .white ? "R" : "r"
                case .queen: ch = p.color == .white ? "Q" : "q"
                case .king: ch = p.color == .white ? "K" : "k"
                }
                chars.append(ch)
            } else {
                chars.append(".")
            }
        }
        chars.append(sideToMove == .white ? "w" : "b")
        chars.append(castling.whiteKingSide ? "K" : "-")
        chars.append(castling.whiteQueenSide ? "Q" : "-")
        chars.append(castling.blackKingSide ? "k" : "-")
        chars.append(castling.blackQueenSide ? "q" : "-")
        let ep = enPassantSquare.map(String.init) ?? "-"
        return String(chars) + ep
    }

    func kingSquare(for color: ChessColor) -> Int? {
        for i in 0..<64 {
            if let p = board[i], p.color == color && p.kind == .king {
                return i
            }
        }
        return nil
    }

    func areKingsAdjacent() -> Bool {
        guard let wk = kingSquare(for: .white), let bk = kingSquare(for: .black) else { return false }
        let dr = abs(wk / 8 - bk / 8)
        let dc = abs(wk % 8 - bk % 8)
        return max(dr, dc) <= 1
    }

    func isSquareAttacked(_ sq: Int, by attacker: ChessColor) -> Bool {
        let tr = sq / 8
        let tc = sq % 8

        // Pawns
        let pawnSourceRow = attacker == .white ? tr + 1 : tr - 1
        if pawnSourceRow >= 0 && pawnSourceRow < 8 {
            for dc in [-1, 1] {
                let pc = tc + dc
                if pc >= 0 && pc < 8 {
                    if let p = board[pawnSourceRow * 8 + pc], p.color == attacker && p.kind == .pawn {
                        return true
                    }
                }
            }
        }

        // Knights
        let knightDeltas = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)]
        for (dr, dc) in knightDeltas {
            let r = tr + dr
            let c = tc + dc
            if r >= 0 && r < 8 && c >= 0 && c < 8 {
                if let p = board[r * 8 + c], p.color == attacker && p.kind == .knight {
                    return true
                }
            }
        }

        // King
        for dr in -1...1 {
            for dc in -1...1 {
                if dr == 0 && dc == 0 { continue }
                let r = tr + dr
                let c = tc + dc
                if r >= 0 && r < 8 && c >= 0 && c < 8 {
                    if let p = board[r * 8 + c], p.color == attacker && p.kind == .king {
                        return true
                    }
                }
            }
        }

        // Orthogonal rays (rook/queen)
        let ortho = [(-1, 0), (1, 0), (0, -1), (0, 1)]
        for (dr, dc) in ortho {
            var r = tr + dr
            var c = tc + dc
            while r >= 0 && r < 8 && c >= 0 && c < 8 {
                if let p = board[r * 8 + c] {
                    if p.color == attacker && (p.kind == .rook || p.kind == .queen) {
                        return true
                    }
                    break
                }
                r += dr
                c += dc
            }
        }

        // Diagonal rays (bishop/queen)
        let diag = [(-1, -1), (-1, 1), (1, -1), (1, 1)]
        for (dr, dc) in diag {
            var r = tr + dr
            var c = tc + dc
            while r >= 0 && r < 8 && c >= 0 && c < 8 {
                if let p = board[r * 8 + c] {
                    if p.color == attacker && (p.kind == .bishop || p.kind == .queen) {
                        return true
                    }
                    break
                }
                r += dr
                c += dc
            }
        }

        return false
    }

    func isInCheck(_ color: ChessColor) -> Bool {
        guard let kingSq = kingSquare(for: color) else { return false }
        if variant == .atomic && areKingsAdjacent() {
            return false
        }
        return isSquareAttacked(kingSq, by: color.opposite)
    }

    func apply(_ move: ChessMove) -> ChessPosition {
        var next = self
        guard let moving = next.board[move.from] else { return next }
        let color = moving.color
        let opponent = color.opposite
        let targetPiece = next.board[move.to]
        let isCapture = (targetPiece != nil) || move.isEnPassant

        // Update castling rights when king or rooks move or get captured
        let homeRow = color == .white ? 7 : 0
        let oppRow = color == .white ? 0 : 7
        if moving.kind == .king {
            if color == .white {
                next.castling.whiteKingSide = false
                next.castling.whiteQueenSide = false
            } else {
                next.castling.blackKingSide = false
                next.castling.blackQueenSide = false
            }
        }
        if moving.kind == .rook {
            let fromCol = move.from % 8
            if move.from / 8 == homeRow {
                if color == .white {
                    if fromCol == next.castling.whiteKingRookCol { next.castling.whiteKingSide = false }
                    if fromCol == next.castling.whiteQueenRookCol { next.castling.whiteQueenSide = false }
                } else {
                    if fromCol == next.castling.blackKingRookCol { next.castling.blackKingSide = false }
                    if fromCol == next.castling.blackQueenRookCol { next.castling.blackQueenSide = false }
                }
            }
        }
        if let tp = targetPiece, tp.kind == .rook && move.to / 8 == oppRow {
            let toCol = move.to % 8
            if opponent == .white {
                if toCol == next.castling.whiteKingRookCol { next.castling.whiteKingSide = false }
                if toCol == next.castling.whiteQueenRookCol { next.castling.whiteQueenSide = false }
            } else {
                if toCol == next.castling.blackKingRookCol { next.castling.blackKingSide = false }
                if toCol == next.castling.blackQueenRookCol { next.castling.blackQueenSide = false }
            }
        }

        next.enPassantSquare = nil

        if move.isCastle {
            let r = homeRow
            let rookFromCol = move.isCastleKingSide
                ? (color == .white ? castling.whiteKingRookCol : castling.blackKingRookCol)
                : (color == .white ? castling.whiteQueenRookCol : castling.blackQueenRookCol)
            let kingDestCol = move.isCastleKingSide ? 6 : 2
            let rookDestCol = move.isCastleKingSide ? 5 : 3
            let rookFromSq = r * 8 + rookFromCol
            let rookPiece = next.board[rookFromSq] ?? ChessPiece(color: color, kind: .rook)
            next.board[move.from] = nil
            next.board[rookFromSq] = nil
            next.board[r * 8 + kingDestCol] = moving
            next.board[r * 8 + rookDestCol] = rookPiece
        } else {
            next.board[move.from] = nil
            if move.isEnPassant {
                let capRow = color == .white ? move.to / 8 + 1 : move.to / 8 - 1
                let capCol = move.to % 8
                next.board[capRow * 8 + capCol] = nil
            }
            let placedPiece = ChessPiece(color: color, kind: move.promotion ?? moving.kind)
            next.board[move.to] = placedPiece

            if moving.kind == .pawn && abs(move.to / 8 - move.from / 8) == 2 {
                let midRow = (move.from / 8 + move.to / 8) / 2
                next.enPassantSquare = midRow * 8 + (move.from % 8)
            }

            // Atomic explosion on capture
            if variant == .atomic && isCapture {
                next.board[move.to] = nil
                let er = move.to / 8
                let ec = move.to % 8
                for dr in -1...1 {
                    for dc in -1...1 {
                        if dr == 0 && dc == 0 { continue }
                        let nr = er + dr
                        let nc = ec + dc
                        if nr >= 0 && nr < 8 && nc >= 0 && nc < 8 {
                            let idx = nr * 8 + nc
                            if let victim = next.board[idx], victim.kind != .pawn {
                                next.board[idx] = nil
                            }
                        }
                    }
                }
                // Update castling rights if a rook exploded
                if next.board[7 * 8 + next.castling.whiteKingRookCol] != ChessPiece(color: .white, kind: .rook) {
                    next.castling.whiteKingSide = false
                }
                if next.board[7 * 8 + next.castling.whiteQueenRookCol] != ChessPiece(color: .white, kind: .rook) {
                    next.castling.whiteQueenSide = false
                }
                if next.board[next.castling.blackKingRookCol] != ChessPiece(color: .black, kind: .rook) {
                    next.castling.blackKingSide = false
                }
                if next.board[next.castling.blackQueenRookCol] != ChessPiece(color: .black, kind: .rook) {
                    next.castling.blackQueenSide = false
                }
            }
        }

        if moving.kind == .pawn || isCapture {
            next.halfMoveClock = 0
        } else {
            next.halfMoveClock += 1
        }
        if color == .black {
            next.fullMoveNumber += 1
        }
        next.sideToMove = opponent

        if next.variant == .threeCheck && next.isInCheck(opponent) {
            if color == .white {
                next.checksGivenByWhite += 1
            } else {
                next.checksGivenByBlack += 1
            }
        }

        return next
    }

    func legalMoves() -> [ChessMove] {
        var pseudo: [ChessMove] = []
        pseudo.reserveCapacity(40)
        let color = sideToMove
        let opp = color.opposite

        for from in 0..<64 {
            guard let piece = board[from], piece.color == color else { continue }
            let r = from / 8
            let c = from % 8

            switch piece.kind {
            case .pawn:
                let dir = color == .white ? -1 : 1
                let startRow = color == .white ? 6 : 1
                let promoRow = color == .white ? 0 : 7
                let oneRow = r + dir
                if oneRow >= 0 && oneRow < 8 {
                    let oneSq = oneRow * 8 + c
                    if board[oneSq] == nil {
                        if oneRow == promoRow {
                            for kind in [PieceKind.queen, .rook, .bishop, .knight] {
                                pseudo.append(ChessMove(from: from, to: oneSq, promotion: kind))
                            }
                        } else {
                            pseudo.append(ChessMove(from: from, to: oneSq))
                            let twoRow = r + 2 * dir
                            if r == startRow && board[twoRow * 8 + c] == nil {
                                pseudo.append(ChessMove(from: from, to: twoRow * 8 + c))
                            }
                        }
                    }

                    for dc in [-1, 1] {
                        let nc = c + dc
                        if nc >= 0 && nc < 8 {
                            let capSq = oneRow * 8 + nc
                            if let target = board[capSq], target.color == opp {
                                if oneRow == promoRow {
                                    for kind in [PieceKind.queen, .rook, .bishop, .knight] {
                                        pseudo.append(ChessMove(from: from, to: capSq, promotion: kind))
                                    }
                                } else {
                                    pseudo.append(ChessMove(from: from, to: capSq))
                                }
                            } else if let ep = enPassantSquare, ep == capSq {
                                pseudo.append(ChessMove(from: from, to: capSq, isEnPassant: true))
                            }
                        }
                    }
                }

            case .knight:
                let deltas = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)]
                for (dr, dc) in deltas {
                    let nr = r + dr
                    let nc = c + dc
                    if nr >= 0 && nr < 8 && nc >= 0 && nc < 8 {
                        let to = nr * 8 + nc
                        if board[to]?.color != color {
                            pseudo.append(ChessMove(from: from, to: to))
                        }
                    }
                }

            case .bishop, .rook, .queen:
                var dirs: [(Int, Int)] = []
                if piece.kind == .bishop || piece.kind == .queen {
                    dirs += [(-1, -1), (-1, 1), (1, -1), (1, 1)]
                }
                if piece.kind == .rook || piece.kind == .queen {
                    dirs += [(-1, 0), (1, 0), (0, -1), (0, 1)]
                }
                for (dr, dc) in dirs {
                    var nr = r + dr
                    var nc = c + dc
                    while nr >= 0 && nr < 8 && nc >= 0 && nc < 8 {
                        let to = nr * 8 + nc
                        if let t = board[to] {
                            if t.color == opp {
                                pseudo.append(ChessMove(from: from, to: to))
                            }
                            break
                        } else {
                            pseudo.append(ChessMove(from: from, to: to))
                        }
                        nr += dr
                        nc += dc
                    }
                }

            case .king:
                for dr in -1...1 {
                    for dc in -1...1 {
                        if dr == 0 && dc == 0 { continue }
                        let nr = r + dr
                        let nc = c + dc
                        if nr >= 0 && nr < 8 && nc >= 0 && nc < 8 {
                            let to = nr * 8 + nc
                            let target = board[to]
                            if target?.color == color { continue }
                            if variant == .atomic && target != nil { continue }
                            pseudo.append(ChessMove(from: from, to: to))
                        }
                    }
                }
                // Castling (classic + Fischer960)
                appendCastlingMoves(from: from, color: color, into: &pseudo)
            }
        }

        // Filter legal moves
        var legal: [ChessMove] = []
        legal.reserveCapacity(pseudo.count)
        for m in pseudo {
            let next = apply(m)
            if variant == .atomic {
                // Illegal if own king exploded
                if next.kingSquare(for: color) == nil { continue }
                // Winning immediately if opponent king exploded
                if next.kingSquare(for: opp) == nil {
                    legal.append(m)
                    continue
                }
                if !next.isInCheck(color) {
                    legal.append(m)
                }
            } else {
                if !next.isInCheck(color) {
                    legal.append(m)
                }
            }
        }
        return legal
    }

    private func appendCastlingMoves(from: Int, color: ChessColor, into list: inout [ChessMove]) {
        if isInCheck(color) { return }
        let row = color == .white ? 7 : 0
        let kCol = color == .white ? castling.whiteKingStartCol : castling.blackKingStartCol
        guard from == row * 8 + kCol else { return }

        let canKingSide = color == .white ? castling.whiteKingSide : castling.blackKingSide
        let canQueenSide = color == .white ? castling.whiteQueenSide : castling.blackQueenSide
        let kRookCol = color == .white ? castling.whiteKingRookCol : castling.blackKingRookCol
        let qRookCol = color == .white ? castling.whiteQueenRookCol : castling.blackQueenRookCol

        if canKingSide {
            if canCastle(row: row, kingCol: kCol, rookCol: kRookCol, kingDestCol: 6, rookDestCol: 5, color: color) {
                list.append(ChessMove(from: from, to: row * 8 + 6, isCastleKingSide: true))
            }
        }
        if canQueenSide {
            if canCastle(row: row, kingCol: kCol, rookCol: qRookCol, kingDestCol: 2, rookDestCol: 3, color: color) {
                list.append(ChessMove(from: from, to: row * 8 + 2, isCastleQueenSide: true))
            }
        }
    }

    private func canCastle(
        row: Int,
        kingCol: Int,
        rookCol: Int,
        kingDestCol: Int,
        rookDestCol: Int,
        color: ChessColor
    ) -> Bool {
        guard let rook = board[row * 8 + rookCol], rook.color == color && rook.kind == .rook else {
            return false
        }
        let minC = min(kingCol, rookCol, kingDestCol, rookDestCol)
        let maxC = max(kingCol, rookCol, kingDestCol, rookDestCol)
        for c in minC...maxC {
            if c == kingCol || c == rookCol { continue }
            if board[row * 8 + c] != nil { return false }
        }
        let kStart = min(kingCol, kingDestCol)
        let kEnd = max(kingCol, kingDestCol)
        for c in kStart...kEnd {
            if isSquareAttacked(row * 8 + c, by: color.opposite) {
                return false
            }
        }
        return true
    }

    func outcome(repetitionCounts: [String: Int] = [:]) -> ChessGameOutcome {
        // Variant-specific instant wins
        if variant == .atomic {
            if kingSquare(for: .black) == nil {
                return .win(winner: .white, reason: "Il Re nero è esploso!")
            }
            if kingSquare(for: .white) == nil {
                return .win(winner: .black, reason: "Il Re bianco è esploso!")
            }
        }
        if variant == .kingOfTheHill {
            if let wk = kingSquare(for: .white), ChessPosition.isCenter(wk) {
                return .win(winner: .white, reason: "Il Re bianco ha conquistato la collina!")
            }
            if let bk = kingSquare(for: .black), ChessPosition.isCenter(bk) {
                return .win(winner: .black, reason: "Il Re nero ha conquistato la collina!")
            }
        }
        if variant == .threeCheck {
            if checksGivenByWhite >= 3 {
                return .win(winner: .white, reason: "3 scacchi dati dal Bianco!")
            }
            if checksGivenByBlack >= 3 {
                return .win(winner: .black, reason: "3 scacchi dati dal Nero!")
            }
        }

        let moves = legalMoves()
        if moves.isEmpty {
            if isInCheck(sideToMove) {
                return .win(winner: sideToMove.opposite, reason: "Scaccomatto!")
            } else {
                return .draw(reason: "Stallo: nessuna mossa legale disponibile.")
            }
        }

        if halfMoveClock >= 100 {
            return .draw(reason: "Patta per la regola delle 50 mosse.")
        }
        if (repetitionCounts[positionKey()] ?? 0) >= 3 {
            return .draw(reason: "Patta per triplice ripetizione.")
        }
        if hasInsufficientMaterial() {
            return .draw(reason: "Patta per materiale insufficiente.")
        }
        return .ongoing
    }

    private func hasInsufficientMaterial() -> Bool {
        if variant == .atomic { return false }
        var minors: [PieceKind] = []
        for p in board {
            guard let p = p, p.kind != .king else { continue }
            if p.kind == .pawn || p.kind == .rook || p.kind == .queen { return false }
            minors.append(p.kind)
        }
        return minors.count <= 1
    }

    func moveNotation(_ move: ChessMove) -> String {
        if move.isCastleKingSide { return "O-O" }
        if move.isCastleQueenSide { return "O-O-O" }
        guard let piece = board[move.from] else { return "" }
        let cap = (board[move.to] != nil) || move.isEnPassant
        let fromStr = ChessPosition.squareName(move.from)
        let toStr = ChessPosition.squareName(move.to)
        var s = ""
        if piece.kind == .pawn {
            s = cap ? "\(fromStr.prefix(1))x\(toStr)" : toStr
        } else {
            s = "\(piece.kind.letter)\(cap ? "x" : "")\(toStr)"
        }
        if let promo = move.promotion {
            s += "=\(promo.letter)"
        }
        let next = apply(move)
        switch next.outcome() {
        case .win: s += "#"
        case .ongoing:
            if next.isInCheck(next.sideToMove) { s += "+" }
        case .draw:
            break
        }
        return s
    }
}

enum ChessAI {
    private static let pawnPST: [Int] = [
         0,  0,  0,  0,  0,  0,  0,  0,
        50, 50, 50, 50, 50, 50, 50, 50,
        10, 10, 20, 30, 30, 20, 10, 10,
         5,  5, 10, 25, 25, 10,  5,  5,
         0,  0,  0, 20, 20,  0,  0,  0,
         5, -5,-10,  0,  0,-10, -5,  5,
         5, 10, 10,-20,-20, 10, 10,  5,
         0,  0,  0,  0,  0,  0,  0,  0
    ]

    private static let knightPST: [Int] = [
        -50,-40,-30,-30,-30,-30,-40,-50,
        -40,-20,  0,  0,  0,  0,-20,-40,
        -30,  0, 10, 15, 15, 10,  0,-30,
        -30,  5, 15, 20, 20, 15,  5,-30,
        -30,  0, 15, 20, 20, 15,  0,-30,
        -30,  5, 10, 15, 15, 10,  5,-30,
        -40,-20,  0,  5,  5,  0,-20,-40,
        -50,-40,-30,-30,-30,-30,-40,-50
    ]

    private static let bishopPST: [Int] = [
        -20,-10,-10,-10,-10,-10,-10,-20,
        -10,  0,  0,  0,  0,  0,  0,-10,
        -10,  0,  5, 10, 10,  5,  0,-10,
        -10,  5,  5, 10, 10,  5,  5,-10,
        -10,  0, 10, 10, 10, 10,  0,-10,
        -10, 10, 10, 10, 10, 10, 10,-10,
        -10,  5,  0,  0,  0,  0,  5,-10,
        -20,-10,-10,-10,-10,-10,-10,-20
    ]

    private static let rookPST: [Int] = [
         0,  0,  0,  0,  0,  0,  0,  0,
         5, 10, 10, 10, 10, 10, 10,  5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
         0,  0,  0,  5,  5,  0,  0,  0
    ]

    private static let queenPST: [Int] = [
        -20,-10,-10, -5, -5,-10,-10,-20,
        -10,  0,  0,  0,  0,  0,  0,-10,
        -10,  0,  5,  5,  5,  5,  0,-10,
         -5,  0,  5,  5,  5,  5,  0, -5,
          0,  0,  5,  5,  5,  5,  0, -5,
        -10,  5,  5,  5,  5,  5,  0,-10,
        -10,  0,  5,  0,  0,  0,  0,-10,
        -20,-10,-10, -5, -5,-10,-10,-20
    ]

    private static let kingPST: [Int] = [
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -20,-30,-30,-40,-40,-30,-30,-20,
        -10,-20,-20,-20,-20,-20,-20,-10,
         20, 20,  0,  0,  0,  0, 20, 20,
         20, 30, 10,  0,  0, 10, 30, 20
    ]

    static func evaluateWhitePerspective(_ pos: ChessPosition) -> Int {
        if pos.variant == .atomic {
            if pos.kingSquare(for: .black) == nil { return 30000 }
            if pos.kingSquare(for: .white) == nil { return -30000 }
        }
        if pos.variant == .kingOfTheHill {
            if let wk = pos.kingSquare(for: .white), ChessPosition.isCenter(wk) { return 30000 }
            if let bk = pos.kingSquare(for: .black), ChessPosition.isCenter(bk) { return -30000 }
        }
        if pos.variant == .threeCheck {
            if pos.checksGivenByWhite >= 3 { return 30000 }
            if pos.checksGivenByBlack >= 3 { return -30000 }
        }

        var score = 0
        for sq in 0..<64 {
            guard let p = pos.board[sq] else { continue }
            let r = sq / 8
            let c = sq % 8
            let pstIdx = p.color == .white ? sq : ((7 - r) * 8 + c)
            let pstVal: Int
            switch p.kind {
            case .pawn: pstVal = pawnPST[pstIdx]
            case .knight: pstVal = knightPST[pstIdx]
            case .bishop: pstVal = bishopPST[pstIdx]
            case .rook: pstVal = rookPST[pstIdx]
            case .queen: pstVal = queenPST[pstIdx]
            case .king:
                if pos.variant == .kingOfTheHill {
                    let dist = max(abs(Double(r) - 3.5), abs(Double(c) - 3.5))
                    pstVal = Int((4.0 - dist) * 35.0)
                } else {
                    pstVal = kingPST[pstIdx]
                }
            }
            let total = p.kind.value + pstVal
            score += p.color == .white ? total : -total
        }

        if pos.variant == .threeCheck {
            score += pos.checksGivenByWhite * 260
            score -= pos.checksGivenByBlack * 260
        }
        return score
    }

    static func evaluateForSideToMove(_ pos: ChessPosition) -> Int {
        let w = evaluateWhitePerspective(pos)
        return pos.sideToMove == .white ? w : -w
    }

    static func rankedMoves(for pos: ChessPosition, depth: Int) -> [(move: ChessMove, score: Int)] {
        let moves = orderMoves(pos.legalMoves(), in: pos)
        guard !moves.isEmpty else { return [] }
        var scored: [(move: ChessMove, score: Int)] = []
        scored.reserveCapacity(moves.count)
        let alpha = -40000
        let beta = 40000

        for m in moves {
            let next = pos.apply(m)
            let score = -negamax(next, depth: max(0, depth - 1), alpha: -beta, beta: -alpha, ply: 1)
            scored.append((m, score))
        }
        scored.sort { $0.score > $1.score }
        return scored
    }

    static func bestMove(for pos: ChessPosition, difficulty: ChessDifficulty) -> ChessMove? {
        let ranked = rankedMoves(for: pos, depth: difficulty.depth)
        guard !ranked.isEmpty else { return nil }
        if difficulty == .easy && ranked.count >= 3 {
            let topScore = ranked[0].score
            let pool = ranked.prefix(4).filter { topScore - $0.score < 160 }
            return pool.randomElement()?.move ?? ranked[0].move
        }
        return ranked[0].move
    }

    private static func orderMoves(_ moves: [ChessMove], in pos: ChessPosition) -> [ChessMove] {
        moves.sorted { a, b in
            movePriority(a, in: pos) > movePriority(b, in: pos)
        }
    }

    private static func movePriority(_ m: ChessMove, in pos: ChessPosition) -> Int {
        var score = 0
        if let cap = pos.board[m.to] {
            let attackerVal = pos.board[m.from]?.kind.value ?? 100
            score += 1000 + cap.kind.value * 10 - attackerVal
        } else if m.isEnPassant {
            score += 1100
        }
        if let promo = m.promotion {
            score += promo.value + 600
        }
        if m.isCastle { score += 180 }
        if ChessPosition.isCenter(m.to) { score += 35 }
        return score
    }

    private static func negamax(_ pos: ChessPosition, depth: Int, alpha: Int, beta: Int, ply: Int) -> Int {
        let side = pos.sideToMove
        if pos.variant == .atomic {
            if pos.kingSquare(for: side) == nil { return -29000 + ply }
            if pos.kingSquare(for: side.opposite) == nil { return 29000 - ply }
        }
        if pos.variant == .kingOfTheHill {
            if let sk = pos.kingSquare(for: side), ChessPosition.isCenter(sk) { return 29000 - ply }
            if let ok = pos.kingSquare(for: side.opposite), ChessPosition.isCenter(ok) { return -29000 + ply }
        }
        if pos.variant == .threeCheck {
            let myChecks = side == .white ? pos.checksGivenByWhite : pos.checksGivenByBlack
            let oppChecks = side == .white ? pos.checksGivenByBlack : pos.checksGivenByWhite
            if myChecks >= 3 { return 29000 - ply }
            if oppChecks >= 3 { return -29000 + ply }
        }

        if depth <= 0 {
            return evaluateForSideToMove(pos)
        }

        let moves = orderMoves(pos.legalMoves(), in: pos)
        if moves.isEmpty {
            if pos.isInCheck(side) {
                return -29000 + ply
            }
            return 0
        }

        var localAlpha = alpha
        var best = -40000
        for m in moves {
            let next = pos.apply(m)
            let score = -negamax(next, depth: depth - 1, alpha: -beta, beta: -localAlpha, ply: ply + 1)
            if score > best {
                best = score
            }
            if score > localAlpha {
                localAlpha = score
            }
            if localAlpha >= beta {
                break
            }
        }
        return best
    }
}

struct TutorAdvice {
    let move: ChessMove
    let notation: String
    let scoreCP: Int
    let title: String
    let reasons: [String]
    let badge: String
}

enum ChessTutor {
    static func advise(for pos: ChessPosition) -> TutorAdvice? {
        let ranked = ChessAI.rankedMoves(for: pos, depth: 2)
        guard let best = ranked.first else { return nil }
        let notation = pos.moveNotation(best.move)
        let reasons = explain(move: best.move, in: pos)
        let evalStr = String(format: "%+.1f", Double(best.score) / 100.0)
        return TutorAdvice(
            move: best.move,
            notation: notation,
            scoreCP: best.score,
            title: "Mossa consigliata: \(notation)",
            reasons: reasons,
            badge: "TUTOR // EVAL \(evalStr)"
        )
    }

    static func evaluatePlayedMove(before: ChessPosition, played: ChessMove) -> (kind: StatusKind, badge: String, title: String, sub: String)? {
        let ranked = ChessAI.rankedMoves(for: before, depth: 2)
        guard let best = ranked.first else { return nil }
        if played == best.move {
            let reasons = explain(move: played, in: before)
            return (
                .success,
                "TUTOR // OTTIMA MOSSA",
                "HAI TROVATO \(before.moveNotation(played))",
                reasons.first ?? "Mossa migliore secondo il motore locale."
            )
        }
        let playedEntry = ranked.first(where: { $0.move == played })
        let playedScore = playedEntry?.score ?? (best.score - 200)
        let drop = best.score - playedScore
        let bestNote = before.moveNotation(best.move)
        let bestReasons = explain(move: best.move, in: before)

        if drop >= 280 {
            return (
                .error,
                "TUTOR // ERRORE GRAVE (-\(String(format: "%.1f", Double(drop) / 100.0)))",
                "MEGLIO ERA \(bestNote)",
                bestReasons.first ?? "Si perdeva un grande vantaggio o materiale."
            )
        } else if drop >= 110 {
            return (
                .warning,
                "TUTOR // IMPRECISIONE (-\(String(format: "%.1f", Double(drop) / 100.0)))",
                "ALTERNATIVA: \(bestNote)",
                bestReasons.first ?? "C'era una mossa più precisa."
            )
        }
        return (
            .neutral,
            "TUTOR // MOSSA SOLIDA",
            "\(before.moveNotation(played)) E GIOCABILE",
            "Idea equivalente: \(bestNote) (\(bestReasons.first ?? "buon controllo della posizione"))."
        )
    }

    static func explain(move: ChessMove, in pos: ChessPosition) -> [String] {
        var reasons: [String] = []
        guard let moving = pos.board[move.from] else { return ["Mossa legale."] }
        let color = moving.color
        let opp = color.opposite
        let target = pos.board[move.to]
        let next = pos.apply(move)

        // Outcome check
        switch next.outcome() {
        case .win(let winner, let reason) where winner == color:
            reasons.append("Chiude subito la partita: \(reason)")
            return reasons
        default:
            break
        }

        // Check / Three-Check
        if next.isInCheck(opp) {
            if pos.variant == .threeCheck {
                let count = color == .white ? next.checksGivenByWhite : next.checksGivenByBlack
                reasons.append("Dà scacco al Re (\(count)/3 scacchi in modalità 3-Scacchi).")
            } else {
                reasons.append("Dà scacco al Re avversario e lo costringe a reagire subito.")
            }
        }

        // Atomic explosion explanation
        if pos.variant == .atomic && (target != nil || move.isEnPassant) {
            var destroyed: [String] = []
            let er = move.to / 8
            let ec = move.to % 8
            for dr in -1...1 {
                for dc in -1...1 {
                    let nr = er + dr
                    let nc = ec + dc
                    if nr >= 0 && nr < 8 && nc >= 0 && nc < 8 {
                        let idx = nr * 8 + nc
                        if let beforeP = pos.board[idx], next.board[idx] == nil, beforeP.color == opp {
                            destroyed.append(beforeP.kind.nameIT)
                        }
                    }
                }
            }
            if !destroyed.isEmpty {
                let uniqueList = Array(Set(destroyed)).joined(separator: ", ")
                reasons.append("Esplosione atomica: elimina \(uniqueList) avversari attorno a \(ChessPosition.squareName(move.to)).")
            }
        } else if let cap = target {
            let undefended = !pos.isSquareAttacked(move.to, by: opp)
            if undefended {
                reasons.append("Cattura un \(cap.kind.nameIT) lasciato indifeso su \(ChessPosition.squareName(move.to)).")
            } else if cap.kind.value > moving.kind.value {
                reasons.append("Scambio vantaggioso: \(moving.kind.nameIT) cattura \(cap.kind.nameIT).")
            } else {
                reasons.append("Cattura \(cap.kind.nameIT) in \(ChessPosition.squareName(move.to)) semplificando la posizione.")
            }
        } else if move.isEnPassant {
            reasons.append("Cattura en passant eliminando il pedone appena avanzato di due caselle.")
        }

        // Promotion
        if let promo = move.promotion {
            reasons.append("Promuove il pedone a \(promo.nameIT) creando un forte vantaggio di materiale.")
        }

        // Castling
        if move.isCastle {
            reasons.append("Arrocca: mette il Re al sicuro e porta subito la Torre in gioco.")
        }

        // King of the Hill progress
        if pos.variant == .kingOfTheHill && moving.kind == .king {
            let oldDist = max(abs(Double(move.from / 8) - 3.5), abs(Double(move.from % 8) - 3.5))
            let newDist = max(abs(Double(move.to / 8) - 3.5), abs(Double(move.to % 8) - 3.5))
            if newDist < oldDist {
                reasons.append("Avvicina il Re al centro della scacchiera (d4/e4/d5/e5) per vincere sulla Collina.")
            }
        }

        // Fork detection (moved piece attacks >= 2 valuable enemy pieces)
        var attackedValuable: [String] = []
        for sq in 0..<64 {
            if let ep = next.board[sq], ep.color == opp && ep.kind != .pawn {
                if pieceAttacks(from: move.to, to: sq, piece: next.board[move.to], in: next) {
                    attackedValuable.append(ep.kind.nameIT)
                }
            }
        }
        if attackedValuable.count >= 2 {
            reasons.append("Forchetta: attacca contemporaneamente \(attackedValuable.prefix(2).joined(separator: " e ")).")
        }

        // Save hanging piece
        if pos.isSquareAttacked(move.from, by: opp) && !pos.isSquareAttacked(move.from, by: color) && moving.kind != .pawn && moving.kind != .king {
            if !next.isSquareAttacked(move.to, by: opp) || next.isSquareAttacked(move.to, by: color) {
                reasons.append("Sposta il \(moving.kind.nameIT) in salvo perché era sotto attacco senza difesa.")
            }
        }

        // Discovered check / line opening
        if next.isInCheck(opp), let oppKing = next.kingSquare(for: opp),
           !pieceAttacks(from: move.to, to: oppKing, piece: next.board[move.to], in: next) {
            reasons.append("Attacco di scoperta: liberando la casa apri una linea di scacco verso il Re.")
        }

        // Opening development
        let homeRow = color == .white ? 7 : 0
        if pos.fullMoveNumber <= 10 && move.from / 8 == homeRow && (moving.kind == .knight || moving.kind == .bishop) {
            reasons.append("Sviluppa un pezzo minore dalla casa iniziale: accelera il controllo della partita.")
        }

        // Center control
        if ChessPosition.isCenter(move.to) {
            reasons.append("Occupa una casa centrale chiave (\(ChessPosition.squareName(move.to))) ampliando lo spazio dei tuoi pezzi.")
        }

        // Pawn push toward promotion
        if moving.kind == .pawn && move.promotion == nil {
            let destRow = move.to / 8
            if (color == .white && destRow <= 2) || (color == .black && destRow >= 5) {
                reasons.append("Avanza un pedone pericoloso verso la promozione.")
            }
        }

        if reasons.isEmpty {
            reasons.append("Migliora coordinazione e attività del \(moving.kind.nameIT) secondo la valutazione posizionale.")
        }
        return reasons
    }

    private static func pieceAttacks(from: Int, to: Int, piece: ChessPiece?, in pos: ChessPosition) -> Bool {
        guard let piece = piece, from != to else { return false }
        let fr = from / 8
        let fc = from % 8
        let tr = to / 8
        let tc = to % 8
        let dr = tr - fr
        let dc = tc - fc

        switch piece.kind {
        case .pawn:
            let dir = piece.color == .white ? -1 : 1
            return dr == dir && abs(dc) == 1
        case .knight:
            return (abs(dr) == 2 && abs(dc) == 1) || (abs(dr) == 1 && abs(dc) == 2)
        case .king:
            return max(abs(dr), abs(dc)) == 1
        case .bishop:
            guard abs(dr) == abs(dc) else { return false }
            return isRayClear(fr: fr, fc: fc, tr: tr, tc: tc, in: pos)
        case .rook:
            guard dr == 0 || dc == 0 else { return false }
            return isRayClear(fr: fr, fc: fc, tr: tr, tc: tc, in: pos)
        case .queen:
            guard dr == 0 || dc == 0 || abs(dr) == abs(dc) else { return false }
            return isRayClear(fr: fr, fc: fc, tr: tr, tc: tc, in: pos)
        }
    }

    private static func isRayClear(fr: Int, fc: Int, tr: Int, tc: Int, in pos: ChessPosition) -> Bool {
        let stepR = (tr - fr).signum()
        let stepC = (tc - fc).signum()
        var r = fr + stepR
        var c = fc + stepC
        while r != tr || c != tc {
            if pos.board[r * 8 + c] != nil { return false }
            r += stepR
            c += stepC
        }
        return true
    }
}
