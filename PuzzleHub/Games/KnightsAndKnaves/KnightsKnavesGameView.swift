import SwiftUI
import Combine

// SAT-verified Knights & Knaves statement AST
enum KKStatement {
    case isKnight(Int)
    case isKnave(Int)
    case sameKind(Int, Int)
    case diffKind(Int, Int)
    case bothKnights(Int, Int)
    case atLeastOneKnight(Int, Int)
    case implies(Int, Int) // if A knight then B knight
    case exactKnightsTotal(Int)

    func eval(_ assign: [Bool]) -> Bool {
        switch self {
        case .isKnight(let a): return assign[a]
        case .isKnave(let a): return !assign[a]
        case .sameKind(let a, let b): return assign[a] == assign[b]
        case .diffKind(let a, let b): return assign[a] != assign[b]
        case .bothKnights(let a, let b): return assign[a] && assign[b]
        case .atLeastOneKnight(let a, let b): return assign[a] || assign[b]
        case .implies(let a, let b): return !assign[a] || assign[b]
        case .exactKnightsTotal(let k): return assign.filter { $0 }.count == k
        }
    }

    func text(names: [String]) -> String {
        switch self {
        case .isKnight(let a): return "\(names[a]) è un Cavaliere."
        case .isKnave(let a): return "\(names[a]) è un Bugiardo."
        case .sameKind(let a, let b): return "\(names[a]) e \(names[b]) sono dello stesso tipo."
        case .diffKind(let a, let b): return "\(names[a]) e \(names[b]) sono di tipo opposto."
        case .bothKnights(let a, let b): return "Sia \(names[a]) sia \(names[b]) sono Cavalieri."
        case .atLeastOneKnight(let a, let b): return "Almeno uno tra \(names[a]) e \(names[b]) è Cavaliere."
        case .implies(let a, let b): return "Se \(names[a]) è Cavaliere, allora anche \(names[b]) lo è."
        case .exactKnightsTotal(let k): return "Tra tutti ci sono esattamente \(k) Cavalieri."
        }
    }
}

struct KKPuzzle {
    let names: [String]
    let statements: [(speaker: Int, stmt: KKStatement)]
    let solution: [Bool] // true = Knight (verità), false = Knave (mente)
}

enum KKSATSolver {
    static func models(count: Int, statements: [(speaker: Int, stmt: KKStatement)]) -> [[Bool]] {
        let total = 1 << count
        var out: [[Bool]] = []
        for mask in 0..<total {
            let assign = (0..<count).map { ((mask >> $0) & 1) == 1 }
            var ok = true
            for (speaker, stmt) in statements {
                if assign[speaker] != stmt.eval(assign) {
                    ok = false
                    break
                }
            }
            if ok {
                out.append(assign)
                if out.count > 1 { return out } // fast early stop
            }
        }
        return out
    }

    static func generate(count: Int) -> KKPuzzle {
        let allNames = ["ALICE", "BRUNO", "CARLA", "DARIO", "ELENA"]
        let names = Array(allNames.prefix(count))

        for _ in 0..<400 {
            var stmts: [(speaker: Int, stmt: KKStatement)] = []
            for sp in 0..<count {
                let others = (0..<count).filter { $0 != sp }.shuffled()
                let a = others[0]
                let b = others.count > 1 ? others[1] : sp
                let pick = Int.random(in: 0...7)
                let stmt: KKStatement
                switch pick {
                case 0: stmt = .isKnight(a)
                case 1: stmt = .isKnave(a)
                case 2: stmt = .sameKind(sp, a)
                case 3: stmt = .diffKind(sp, a)
                case 4: stmt = .bothKnights(a, b)
                case 5: stmt = .atLeastOneKnight(a, b)
                case 6: stmt = .implies(a, b)
                default: stmt = .exactKnightsTotal(Int.random(in: 1...max(1, count - 1)))
                }
                stmts.append((sp, stmt))
            }
            let sols = models(count: count, statements: stmts)
            if sols.count == 1 {
                return KKPuzzle(names: names, statements: stmts, solution: sols[0])
            }
        }

        // Guaranteed unique 3-person fallback
        let fallbackStmts: [(Int, KKStatement)] = [
            (0, .isKnave(1)),
            (1, .sameKind(0, 2)),
            (2, .isKnave(0))
        ]
        let sol = models(count: 3, statements: fallbackStmts).first ?? [true, false, false]
        return KKPuzzle(names: Array(allNames.prefix(3)), statements: fallbackStmts, solution: sol)
    }
}

final class KnightsKnavesViewModel: ObservableObject {
    @Published var characterCount: Int = 3
    @Published var puzzle: KKPuzzle = KKSATSolver.generate(count: 3)
    @Published var guesses: [Bool?] = [nil, nil, nil]
    @Published var won: Bool = false
    @Published var showTruthCheck: Bool = false

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "SAT // SOLUZIONE UNICA"
    @Published var statusTitle: String = "CHI DICE LA VERITA?"
    @Published var statusSub: String = "Il Cavaliere dice sempre il vero. Il Bugiardo mente sempre."

    var onWin: (() -> Void)?

    func setCount(_ n: Int) {
        characterCount = n
        newPuzzle()
    }

    func newPuzzle() {
        let p = KKSATSolver.generate(count: characterCount)
        puzzle = p
        guesses = Array(repeating: nil, count: p.names.count)
        won = false
        showTruthCheck = false
        statusKind = .neutral
        statusBadge = "SAT // \(p.names.count) PERSONAGGI"
        statusTitle = "CHI DICE LA VERITA?"
        statusSub = "Un solo assegnamento soddisfa tutte le frasi (verificato via SAT)."
    }

    func cycleGuess(_ idx: Int) {
        guard !won else { return }
        switch guesses[idx] {
        case nil: guesses[idx] = true
        case .some(true): guesses[idx] = false
        case .some(false): guesses[idx] = nil
        }
        Haptics.selection()
    }

    func verify() {
        guard !won else { return }
        guard guesses.allSatisfy({ $0 != nil }) else {
            statusKind = .warning
            statusBadge = "INCOMPLETO"
            statusTitle = "ASSEGNA TUTTI I PERSONAGGI"
            statusSub = "Tocca ogni nome per scegliere Cavaliere o Bugiardo."
            return
        }
        let chosen = guesses.compactMap { $0 }
        if chosen == puzzle.solution {
            won = true
            showTruthCheck = true
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "SAT // SODDISFATTO"
            statusTitle = "DEDUZIONE PERFETTA!"
            statusSub = "Ogni frase è coerente con l'identità di chi la pronuncia."
        } else {
            showTruthCheck = true
            Haptics.error()
            statusKind = .error
            statusBadge = "CONTRADDIZIONE"
            statusTitle = "QUALCHE FRASE NON TORNA"
            statusSub = "Controlla le righe contrassegnate con [CONFLITTO] qui sotto."
        }
    }

    func hint() {
        guard !won else { return }
        for i in 0..<puzzle.solution.count where guesses[i] != puzzle.solution[i] {
            guesses[i] = puzzle.solution[i]
            let role = puzzle.solution[i] ? "CAVALIERE" : "BUGIARDO"
            Haptics.selection()
            statusKind = .info
            statusBadge = "HINT // SAT"
            statusTitle = "\(puzzle.names[i]) = \(role)"
            statusSub = "Rivelato dall'unico modello soddisfacibile."
            return
        }
    }
}

struct KnightsKnavesGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = KnightsKnavesViewModel()

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "KNIGHTS & KNAVES", trailingBadge: "SAT") {
                        dismiss()
                    }

                    HStack(spacing: 8) {
                        BrutalistSegmented(
                            options: [(3, "[3]"), (4, "[4]"), (5, "[5]")],
                            selection: Binding(get: { vm.characterCount }, set: { vm.setCount($0) }),
                            height: 44
                        )
                        Button("GENERA") {
                            Haptics.light()
                            vm.newPuzzle()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .accent))
                        .frame(width: 104)
                    }

                    VStack(spacing: 8) {
                        ForEach(Array(vm.puzzle.statements.enumerated()), id: \.offset) { idx, item in
                            statementCard(idx: idx, speaker: item.speaker, stmt: item.stmt)
                        }
                    }

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button("HINT") { vm.hint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface))
                            .disabled(vm.won)
                        Button("VERIFICA") { vm.verify() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink))
                            .disabled(vm.won)
                    }

                    if vm.won {
                        Button("NUOVO ENIGMA →") {
                            vm.newPuzzle()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .success))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .knights) }
        }
    }

    private func statementCard(idx: Int, speaker: Int, stmt: KKStatement) -> some View {
        let p = theme.palette
        let guess = idx < vm.guesses.count ? vm.guesses[idx] : nil
        let badgeText: String = {
            switch guess {
            case nil: return "[?]"
            case .some(true): return "CAVALIERE"
            case .some(false): return "BUGIARDO"
            }
        }()
        let badgeBg: Color = {
            switch guess {
            case nil: return p.paperAlt
            case .some(true): return p.success
            case .some(false): return theme.accentColor
            }
        }()
        let badgeFg: Color = guess == nil ? p.ink : .white

        var conflictText: String? = nil
        if vm.showTruthCheck, vm.guesses.allSatisfy({ $0 != nil }) {
            let assign = vm.guesses.compactMap { $0 }
            let val = stmt.eval(assign)
            let ok = (assign[speaker] == val)
            conflictText = ok ? "OK (\(val ? "VERO" : "FALSO"))" : "CONFLITTO: frase \(val ? "VERA" : "FALSA")"
        }

        return Button {
            vm.cycleGuess(speaker)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(vm.puzzle.names[speaker])
                        .font(BrutalistFont.display(15, weight: .black))
                        .foregroundColor(p.ink)
                    Spacer()
                    Text(badgeText)
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .foregroundColor(badgeFg)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(badgeBg)
                        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 1.5))
                }
                Text("“\(stmt.text(names: vm.puzzle.names))”")
                    .font(BrutalistFont.mono(11, weight: .regular))
                    .foregroundColor(p.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if let ct = conflictText {
                    Text(ct)
                        .font(BrutalistFont.mono(9, weight: .bold))
                        .foregroundColor(ct.hasPrefix("OK") ? p.success : theme.accentColor)
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
        }
        .buttonStyle(.plain)
    }
}
