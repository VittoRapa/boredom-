import SwiftUI
import Combine

enum SudokuVariant: String, CaseIterable, Identifiable {
    case classic = "CLASSICO"
    case diagonal = "DIAGONALE"
    case nonConsec = "NON-CONS."
    case killer = "KILLER"

    var id: String { rawValue }

    var size: Int {
        switch self {
        case .classic, .diagonal: return 9
        case .nonConsec, .killer: return 6
        }
    }

    var boxRows: Int { size == 9 ? 3 : 2 }
    var boxCols: Int { 3 }

    var rule: String {
        switch self {
        case .classic: return "1–9 in ogni riga, colonna e riquadro 3×3."
        case .diagonal: return "1–9 anche sulle due diagonali principali."
        case .nonConsec: return "1–6; celle ortogonali vicine non possono differire di 1."
        case .killer: return "1–6; somma di ogni gabbia pari al numero in alto a sinistra, senza ripetizioni."
        }
    }
}

struct KillerCage: Identifiable {
    let id: Int
    let cells: [Int]
    let sum: Int
}

struct SudokuPuzzle {
    let variant: SudokuVariant
    let size: Int
    let solution: [Int]
    let givens: [Bool]
    let cages: [KillerCage]
}

enum SudokuGenerator {
    static func isValid(
        _ val: Int,
        at idx: Int,
        in grid: [Int],
        variant: SudokuVariant
    ) -> Bool {
        let n = variant.size
        let br = variant.boxRows
        let bc = variant.boxCols
        let r = idx / n
        let c = idx % n

        for i in 0..<n {
            if grid[r * n + i] == val { return false }
            if grid[i * n + c] == val { return false }
        }

        let boxR0 = (r / br) * br
        let boxC0 = (c / bc) * bc
        for dr in 0..<br {
            for dc in 0..<bc {
                if grid[(boxR0 + dr) * n + (boxC0 + dc)] == val { return false }
            }
        }

        if variant == .diagonal {
            if r == c {
                for i in 0..<n where grid[i * n + i] == val { return false }
            }
            if r + c == n - 1 {
                for i in 0..<n where grid[i * n + (n - 1 - i)] == val { return false }
            }
        }

        if variant == .nonConsec {
            let neighbors = [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)]
            for (nr, nc) in neighbors where nr >= 0 && nr < n && nc >= 0 && nc < n {
                let nv = grid[nr * n + nc]
                if nv != 0 && abs(nv - val) == 1 { return false }
            }
        }
        return true
    }

    private static func fill(grid: inout [Int], variant: SudokuVariant, steps: inout Int, maxSteps: Int) -> Bool {
        let n = variant.size
        if steps >= maxSteps { return false }
        steps += 1

        // MRV cell pick
        var bestIdx = -1
        var bestCandidates: [Int] = []

        for idx in 0..<(n * n) where grid[idx] == 0 {
            var cands: [Int] = []
            for v in 1...n where isValid(v, at: idx, in: grid, variant: variant) {
                cands.append(v)
            }
            if cands.isEmpty { return false }
            if bestIdx == -1 || cands.count < bestCandidates.count {
                bestIdx = idx
                bestCandidates = cands
                if cands.count == 1 { break }
            }
        }

        if bestIdx == -1 { return true }
        bestCandidates.shuffle()
        for v in bestCandidates {
            grid[bestIdx] = v
            if fill(grid: &grid, variant: variant, steps: &steps, maxSteps: maxSteps) {
                return true
            }
            grid[bestIdx] = 0
        }
        return false
    }

    static func generate(variant: SudokuVariant) -> SudokuPuzzle {
        let n = variant.size
        let total = n * n
        var grid = [Int](repeating: 0, count: total)

        for _ in 0..<10 {
            grid = [Int](repeating: 0, count: total)
            var steps = 0
            if fill(grid: &grid, variant: variant, steps: &steps, maxSteps: 20000) {
                break
            }
        }

        // Guaranteed fallback for rare non-consecutive random restarts
        if grid.contains(0) {
            if variant == .nonConsec {
                grid = [
                    2, 4, 6, 1, 3, 5,
                    5, 1, 3, 4, 6, 2,
                    3, 6, 2, 5, 1, 4,
                    6, 4, 1, 3, 5, 2,
                    1, 5, 3, 6, 2, 4,
                    4, 2, 6, 1, 3, 5
                ]
                // Ensure fallback strictly valid by simple fallback to classic 6x6 if needed
                var check = [Int](repeating: 0, count: 36)
                var ok = true
                for i in 0..<36 {
                    if !isValid(grid[i], at: i, in: check, variant: variant) {
                        ok = false
                        break
                    }
                    check[i] = grid[i]
                }
                if !ok {
                    grid = buildLatin6()
                }
            } else {
                grid = buildClassicFallback(n: n)
            }
        }

        var givens = [Bool](repeating: false, count: total)
        var cages: [KillerCage] = []

        if variant == .killer {
            cages = buildCages(from: grid, n: n)
            // Keep 2 anchor givens for fast, enjoyable entry
            let anchors = (0..<total).shuffled().prefix(2)
            for a in anchors { givens[a] = true }
        } else {
            let clueCount: Int
            switch variant {
            case .classic: clueCount = 36
            case .diagonal: clueCount = 32
            case .nonConsec: clueCount = 12
            case .killer: clueCount = 2
            }
            var indices = Array(0..<total)
            indices.shuffle()
            for idx in indices.prefix(clueCount) {
                givens[idx] = true
            }
        }

        return SudokuPuzzle(variant: variant, size: n, solution: grid, givens: givens, cages: cages)
    }

    private static func buildLatin6() -> [Int] {
        var grid = [Int](repeating: 0, count: 36)
        var steps = 0
        _ = fill(grid: &grid, variant: .killer, steps: &steps, maxSteps: 10000)
        return grid
    }

    private static func buildClassicFallback(n: Int) -> [Int] {
        if n == 9 {
            let base = [
                1, 2, 3, 4, 5, 6, 7, 8, 9,
                4, 5, 6, 7, 8, 9, 1, 2, 3,
                7, 8, 9, 1, 2, 3, 4, 5, 6,
                2, 3, 4, 5, 6, 7, 8, 9, 1,
                5, 6, 7, 8, 9, 1, 2, 3, 4,
                8, 9, 1, 2, 3, 4, 5, 6, 7,
                3, 4, 5, 6, 7, 8, 9, 1, 2,
                6, 7, 8, 9, 1, 2, 3, 4, 5,
                9, 1, 2, 3, 4, 5, 6, 7, 8
            ]
            return base
        }
        return buildLatin6()
    }

    private static func buildCages(from solution: [Int], n: Int) -> [KillerCage] {
        var assigned = [Int](repeating: -1, count: n * n)
        var cages: [KillerCage] = []
        let order = Array(0..<(n * n)).shuffled()

        for start in order where assigned[start] == -1 {
            let cid = cages.count
            var cells = [start]
            var vals = Set([solution[start]])
            assigned[start] = cid
            let targetLen = Int.random(in: 2...3)

            while cells.count < targetLen {
                let tail = cells.randomElement() ?? start
                let r = tail / n
                let c = tail % n
                let candidates: [(Int, Int)] = [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)]
                var nbs: [Int] = []
                for (nr, nc) in candidates where nr >= 0 && nr < n && nc >= 0 && nc < n {
                    let nextIdx = nr * n + nc
                    if assigned[nextIdx] == -1 && !vals.contains(solution[nextIdx]) {
                        nbs.append(nextIdx)
                    }
                }
                guard let pick = nbs.randomElement() else { break }
                assigned[pick] = cid
                cells.append(pick)
                vals.insert(solution[pick])
            }
            cells.sort()
            let sum = cells.reduce(0) { $0 + solution[$1] }
            cages.append(KillerCage(id: cid, cells: cells, sum: sum))
        }
        return cages
    }
}

final class SudokuViewModel: ObservableObject {
    @Published var variant: SudokuVariant = .classic
    @Published var puzzle: SudokuPuzzle
    @Published var board: [Int] = []
    @Published var notes: [Set<Int>] = []
    @Published var selected: Int? = nil
    @Published var noteMode: Bool = false
    @Published var won: Bool = false
    @Published var isGenerating: Bool = false

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "SUDOKU // CLASSICO"
    @Published var statusTitle: String = "COMPLETA LA GRIGLIA"
    @Published var statusSub: String = "1–9 in ogni riga, colonna e riquadro 3×3."

    var onWin: (() -> Void)?

    init() {
        let initial = SudokuGenerator.generate(variant: .classic)
        self.puzzle = initial
        self.applyPuzzle(initial)
    }

    private func applyPuzzle(_ p: SudokuPuzzle) {
        let total = p.size * p.size
        puzzle = p
        board = (0..<total).map { p.givens[$0] ? p.solution[$0] : 0 }
        notes = Array(repeating: Set<Int>(), count: total)
        selected = nil
        won = false
        statusKind = .neutral
        statusBadge = "SUDOKU // \(p.variant.rawValue)"
        statusTitle = "COMPLETA LA GRIGLIA"
        statusSub = p.variant.rule
    }

    func setVariant(_ next: SudokuVariant) {
        variant = next
        newGame()
    }

    func newGame() {
        guard !isGenerating else { return }
        isGenerating = true
        let v = variant
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let gen = SudokuGenerator.generate(variant: v)
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isGenerating = false
                self.applyPuzzle(gen)
            }
        }
    }

    func tapCell(_ idx: Int) {
        selected = idx
        Haptics.selection()
    }

    func enterDigit(_ d: Int) {
        guard let idx = selected, !won, !puzzle.givens[idx] else { return }
        if noteMode {
            if notes[idx].contains(d) {
                notes[idx].remove(d)
            } else {
                notes[idx].insert(d)
            }
            Haptics.selection()
            return
        }
        board[idx] = d
        notes[idx].removeAll()
        Haptics.light()
        checkState()
    }

    func clearCell() {
        guard let idx = selected, !won, !puzzle.givens[idx] else { return }
        board[idx] = 0
        notes[idx].removeAll()
        Haptics.light()
    }

    func hint() {
        guard !won else { return }
        let target: Int?
        if let sel = selected, !puzzle.givens[sel], board[sel] != puzzle.solution[sel] {
            target = sel
        } else {
            target = (0..<board.count).first { !puzzle.givens[$0] && board[$0] != puzzle.solution[$0] }
        }
        guard let idx = target else { return }
        board[idx] = puzzle.solution[idx]
        notes[idx].removeAll()
        selected = idx
        Haptics.selection()
        statusKind = .info
        statusBadge = "HINT"
        statusTitle = "CELLA (\(idx / puzzle.size + 1),\(idx % puzzle.size + 1)) = \(puzzle.solution[idx])"
        statusSub = "Valore ricavato dalla soluzione valida del generatore."
        checkState()
    }

    func hasConflict(at idx: Int) -> Bool {
        let val = board[idx]
        guard val != 0 else { return false }
        var temp = board
        temp[idx] = 0
        if !SudokuGenerator.isValid(val, at: idx, in: temp, variant: puzzle.variant) {
            return true
        }
        if puzzle.variant == .killer, let cage = cage(for: idx) {
            let vals = cage.cells.map { board[$0] }.filter { $0 != 0 }
            if vals.filter({ $0 == val }).count > 1 { return true }
            if vals.count == cage.cells.count && vals.reduce(0, +) != cage.sum { return true }
        }
        return false
    }

    func cage(for idx: Int) -> KillerCage? {
        puzzle.cages.first { $0.cells.contains(idx) }
    }

    private func checkState() {
        if board.contains(0) { return }
        let anyConflict = (0..<board.count).contains { hasConflict(at: $0) }
        if !anyConflict {
            won = true
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "RISOLTO // \(puzzle.variant.rawValue)"
            statusTitle = "SUDOKU COMPLETATO"
            statusSub = "Tutti i vincoli rispettati senza errori."
        } else {
            statusKind = .error
            statusBadge = "CONTROLLO"
            statusTitle = "CI SONO CONFLITTI"
            statusSub = "Correggi le celle evidenziate in rosso."
        }
    }
}

struct SudokuGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = SudokuViewModel()
    @State private var boardWidth: CGFloat = 335

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "SUDOKU", trailingBadge: "\(vm.puzzle.size)x\(vm.puzzle.size)") {
                        dismiss()
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(SudokuVariant.allCases) { v in
                                let active = vm.variant == v
                                Button {
                                    Haptics.selection()
                                    vm.setVariant(v)
                                } label: {
                                    Text("[\(v.rawValue)]")
                                        .font(BrutalistFont.mono(10, weight: .bold))
                                        .foregroundColor(active ? theme.onInkColor : theme.palette.ink)
                                        .padding(.horizontal, 9)
                                        .frame(minHeight: 36)
                                        .background(active ? theme.palette.ink : theme.palette.surface)
                                        .overlay(Rectangle().strokeBorder(theme.palette.ink, lineWidth: 1.5))
                                }
                                .buttonStyle(.plain)
                                .disabled(vm.isGenerating)
                            }
                        }
                    }

                    boardView

                    numberPad

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button(vm.noteMode ? "[NOTE: ON]" : "[NOTE: OFF]") {
                            Haptics.selection()
                            vm.noteMode.toggle()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: vm.noteMode ? .ink : .alt, fontSize: 11))

                        Button("CANCELLA") { vm.clearCell() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface, fontSize: 11))

                        Button("HINT") { vm.hint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink, fontSize: 11))
                    }

                    Button("NUOVO SCHEMA") {
                        Haptics.light()
                        vm.newGame()
                    }
                    .buttonStyle(BrutalistButtonStyle(variant: .accent))
                    .disabled(vm.isGenerating)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .sudoku) }
        }
    }

    private var boardView: some View {
        let n = vm.puzzle.size
        let br = vm.puzzle.variant.boxRows
        let bc = vm.puzzle.variant.boxCols
        let cell = max(28, floor(boardWidth / CGFloat(n)))
        let side = cell * CGFloat(n)

        return VStack(spacing: 0) {
            ForEach(0..<n, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<n, id: \.self) { c in
                        let idx = r * n + c
                        cellView(idx: idx, r: r, c: c, n: n, br: br, bc: bc, size: cell)
                    }
                }
            }
        }
        .frame(width: side)
        .overlay(Rectangle().strokeBorder(theme.palette.ink, lineWidth: 2.5))
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(8)
        .brutalistBox(fill: theme.palette.surface, border: theme.palette.ink, lineWidth: 2)
    }

    @ViewBuilder
    private func cellView(idx: Int, r: Int, c: Int, n: Int, br: Int, bc: Int, size: CGFloat) -> some View {
        let p = theme.palette
        let val = vm.board[idx]
        let isGiven = vm.puzzle.givens[idx]
        let isSelected = vm.selected == idx
        let conflict = vm.hasConflict(at: idx)
        let isDiag = vm.puzzle.variant == .diagonal && (r == c || r + c == n - 1)
        let cage = vm.puzzle.variant == .killer ? vm.cage(for: idx) : nil
        let isCageHead = cage?.cells.first == idx

        let bg: Color = {
            if isSelected { return theme.accentSoftColor }
            if conflict { return theme.accentColor.opacity(0.28) }
            if isDiag { return p.infoSoft.opacity(0.75) }
            if let cage {
                let shades = [p.paperAlt.opacity(0.7), p.surface, p.infoSoft.opacity(0.42), p.warningSoft.opacity(0.45)]
                return shades[cage.id % shades.count]
            }
            return p.surface
        }()

        ZStack(alignment: .topLeading) {
            bg

            if isCageHead, let sum = cage?.sum {
                Text("\(sum)")
                    .font(BrutalistFont.mono(max(8, size * 0.2), weight: .black))
                    .foregroundColor(theme.accentColor)
                    .padding(.leading, 2)
                    .padding(.top, 1)
            }

            if val != 0 {
                Text("\(val)")
                    .font(BrutalistFont.mono(size * 0.48, weight: isGiven ? .black : .bold))
                    .foregroundColor(conflict ? theme.accentColor : (isGiven ? p.ink : p.info))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !vm.notes[idx].isEmpty {
                Text(vm.notes[idx].sorted().map(String.init).joined())
                    .font(BrutalistFont.mono(max(7, size * 0.21), weight: .bold))
                    .foregroundColor(p.muted)
                    .lineLimit(2)
                    .padding(2)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: size, height: size)
        .overlay(Rectangle().strokeBorder(p.ink.opacity(0.28), lineWidth: 0.75))
        .overlay(alignment: .top) {
            if r > 0 && r % br == 0 {
                Rectangle().fill(p.ink).frame(height: 2.2)
            }
        }
        .overlay(alignment: .leading) {
            if c > 0 && c % bc == 0 {
                Rectangle().fill(p.ink).frame(width: 2.2)
            }
        }
        .overlay {
            if isSelected {
                Rectangle().strokeBorder(theme.accentColor, lineWidth: 2.5)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            vm.tapCell(idx)
        }
    }

    private var numberPad: some View {
        let n = vm.puzzle.size
        return HStack(spacing: 5) {
            ForEach(1...n, id: \.self) { d in
                Button {
                    vm.enterDigit(d)
                } label: {
                    Text("\(d)")
                        .font(BrutalistFont.mono(n == 9 ? 15 : 17, weight: .black))
                        .foregroundColor(theme.palette.ink)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .brutalistBox(fill: theme.palette.surface, border: theme.palette.ink, lineWidth: 1.5)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
