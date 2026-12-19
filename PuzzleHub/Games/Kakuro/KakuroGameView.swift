import SwiftUI
import Combine

struct KakuroRun {
    let cells: [Int]
    let sum: Int
}

struct KakuroPuzzle {
    let size: Int
    let playable: [Bool]
    let solution: [Int]
    let acrossRuns: [KakuroRun]
    let downRuns: [KakuroRun]
    let clueAcross: [Int: Int] // blockIdx -> sum
    let clueDown: [Int: Int]   // blockIdx -> sum

    static func generate(size: Int) -> KakuroPuzzle {
        // Clean guaranteed-valid Kakuro templates (row 0 & col 0 are clue headers)
        let layouts: [[String]] = size == 5 ? [
            [
                "#####",
                "#..##",
                "#...#",
                "##...",
                "##..#"
            ],
            [
                "#####",
                "#...#",
                "#..##",
                "#...#",
                "##..#"
            ]
        ] : [
            [
                "######",
                "#..###",
                "#...##",
                "#....#",
                "##...#",
                "###..#"
            ]
        ]

        let layout = layouts.randomElement() ?? layouts[0]
        var playable = [Bool](repeating: false, count: size * size)
        for r in 0..<size {
            let chars = Array(layout[r])
            for c in 0..<size {
                playable[r * size + c] = (chars[c] == ".")
            }
        }

        // Extract horizontal & vertical runs
        var acrossRuns: [KakuroRun] = []
        var downRuns: [KakuroRun] = []
        var cellAcrossRun = [Int](repeating: -1, count: size * size)
        var cellDownRun = [Int](repeating: -1, count: size * size)
        var acrossHeaderForRun: [Int] = []
        var downHeaderForRun: [Int] = []

        for r in 0..<size {
            var c = 0
            while c < size {
                if playable[r * size + c] {
                    let start = c
                    var cells: [Int] = []
                    while c < size && playable[r * size + c] {
                        cells.append(r * size + c)
                        c += 1
                    }
                    let rid = acrossRuns.count
                    for idx in cells { cellAcrossRun[idx] = rid }
                    acrossRuns.append(KakuroRun(cells: cells, sum: 0))
                    acrossHeaderForRun.append(r * size + max(0, start - 1))
                } else {
                    c += 1
                }
            }
        }
        for c in 0..<size {
            var r = 0
            while r < size {
                if playable[r * size + c] {
                    let start = r
                    var cells: [Int] = []
                    while r < size && playable[r * size + c] {
                        cells.append(r * size + c)
                        r += 1
                    }
                    let rid = downRuns.count
                    for idx in cells { cellDownRun[idx] = rid }
                    downRuns.append(KakuroRun(cells: cells, sum: 0))
                    downHeaderForRun.append(max(0, start - 1) * size + c)
                } else {
                    r += 1
                }
            }
        }

        // Backtrack random valid digits 1..9 with zero repeats in any run
        var sol = [Int](repeating: 0, count: size * size)
        let activeCells = (0..<(size * size)).filter { playable[$0] }
        func fill(_ pos: Int) -> Bool {
            if pos == activeCells.count { return true }
            let idx = activeCells[pos]
            let aRun = cellAcrossRun[idx]
            let dRun = cellDownRun[idx]
            for d in Array(1...9).shuffled() {
                if aRun >= 0 && acrossRuns[aRun].cells.contains(where: { sol[$0] == d }) { continue }
                if dRun >= 0 && downRuns[dRun].cells.contains(where: { sol[$0] == d }) { continue }
                sol[idx] = d
                if fill(pos + 1) { return true }
                sol[idx] = 0
            }
            return false
        }
        _ = fill(0)

        var clueAcross: [Int: Int] = [:]
        var clueDown: [Int: Int] = [:]
        var finalAcross: [KakuroRun] = []
        var finalDown: [KakuroRun] = []

        for (i, run) in acrossRuns.enumerated() {
            let s = run.cells.reduce(0) { $0 + sol[$1] }
            finalAcross.append(KakuroRun(cells: run.cells, sum: s))
            clueAcross[acrossHeaderForRun[i]] = s
        }
        for (i, run) in downRuns.enumerated() {
            let s = run.cells.reduce(0) { $0 + sol[$1] }
            finalDown.append(KakuroRun(cells: run.cells, sum: s))
            clueDown[downHeaderForRun[i]] = s
        }

        return KakuroPuzzle(
            size: size,
            playable: playable,
            solution: sol,
            acrossRuns: finalAcross,
            downRuns: finalDown,
            clueAcross: clueAcross,
            clueDown: clueDown
        )
    }
}

final class KakuroViewModel: ObservableObject {
    @Published var size: Int = 5
    @Published var puzzle: KakuroPuzzle = KakuroPuzzle.generate(size: 5)
    @Published var board: [Int] = []
    @Published var selected: Int? = nil
    @Published var won: Bool = false

    var onWin: (() -> Void)?

    init() {
        newGame()
    }

    func setSize(_ n: Int) {
        size = n
        newGame()
    }

    func newGame() {
        let p = KakuroPuzzle.generate(size: size)
        puzzle = p
        board = [Int](repeating: 0, count: size * size)
        // Give 1 starting anchor digit so players have quick momentum
        if let first = (0..<(size * size)).first(where: { p.playable[$0] }) {
            board[first] = p.solution[first]
        }
        selected = nil
        won = false
    }

    func enter(_ d: Int) {
        guard let sel = selected, !won, puzzle.playable[sel] else { return }
        board[sel] = d
        Haptics.light()
        checkWin()
    }

    func clear() {
        guard let sel = selected, !won, puzzle.playable[sel] else { return }
        board[sel] = 0
        Haptics.light()
    }

    func hint() {
        guard !won else { return }
        guard let idx = (0..<(size * size)).first(where: { puzzle.playable[$0] && board[$0] != puzzle.solution[$0] }) else { return }
        board[idx] = puzzle.solution[idx]
        selected = idx
        Haptics.selection()
        checkWin()
    }

    func hasConflict(at idx: Int) -> Bool {
        let val = board[idx]
        guard puzzle.playable[idx], val != 0 else { return false }
        for run in puzzle.acrossRuns + puzzle.downRuns where run.cells.contains(idx) {
            let vals = run.cells.map { board[$0] }.filter { $0 != 0 }
            if vals.filter({ $0 == val }).count > 1 { return true }
            if vals.count == run.cells.count && vals.reduce(0, +) != run.sum { return true }
        }
        return false
    }

    private func checkWin() {
        let filled = (0..<(size * size)).allSatisfy { !puzzle.playable[$0] || board[$0] != 0 }
        guard filled else { return }
        let ok = !(0..<(size * size)).contains { hasConflict(at: $0) }
        if ok {
            won = true
            Haptics.success()
            onWin?()
        }
    }
}

struct KakuroGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = KakuroViewModel()
    @State private var boardWidth: CGFloat = 330

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "KAKURO", trailingBadge: "\(vm.size)x\(vm.size)") {
                        dismiss()
                    }

                    HStack(spacing: 8) {
                        BrutalistSegmented(
                            options: [(5, "[5x5]"), (6, "[6x6]")],
                            selection: Binding(get: { vm.size }, set: { vm.setSize($0) }),
                            height: 44
                        )
                        Button("NUOVA") {
                            Haptics.light()
                            vm.newGame()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .accent))
                        .frame(width: 96)
                    }

                    boardView

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 5), spacing: 5) {
                        ForEach(1...9, id: \.self) { d in
                            Button("\(d)") { vm.enter(d) }
                                .buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 42, fontSize: 15))
                        }
                        Button("⌫") { vm.clear() }
                            .buttonStyle(BrutalistButtonStyle(variant: .alt, minHeight: 42, fontSize: 15))
                    }

                    BrutalistStatusBox(
                        kind: vm.won ? .success : .neutral,
                        badge: vm.won ? "RISOLTO" : "SOMME INCROCIATE",
                        title: vm.won ? "KAKURO COMPLETATO!" : "CIFRE 1–9 SENZA RIPETIZIONI",
                        subtitle: "In alto a destra = somma riga. In basso a sinistra = somma colonna."
                    )

                    Button("HINT") { vm.hint() }
                        .buttonStyle(BrutalistButtonStyle(variant: .ink))
                        .disabled(vm.won)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .kakuro) }
        }
    }

    private var boardView: some View {
        let p = theme.palette
        let n = vm.size
        let cell = max(40, floor(boardWidth / CGFloat(n)))

        return VStack(spacing: 0) {
            ForEach(0..<n, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<n, id: \.self) { c in
                        let idx = r * n + c
                        if vm.puzzle.playable[idx] {
                            let val = vm.board[idx]
                            let sel = vm.selected == idx
                            let conf = vm.hasConflict(at: idx)
                            ZStack {
                                sel ? theme.accentSoftColor : (conf ? theme.accentColor.opacity(0.25) : p.surface)
                                if val > 0 {
                                    Text("\(val)")
                                        .font(BrutalistFont.mono(cell * 0.44, weight: .black))
                                        .foregroundColor(conf ? theme.accentColor : p.ink)
                                }
                            }
                            .frame(width: cell, height: cell)
                            .overlay(Rectangle().strokeBorder(sel ? theme.accentColor : p.ink, lineWidth: sel ? 2.5 : 1.5))
                            .contentShape(Rectangle())
                            .onTapGesture {
                                vm.selected = idx
                                Haptics.selection()
                            }
                        } else {
                            let across = vm.puzzle.clueAcross[idx]
                            let down = vm.puzzle.clueDown[idx]
                            ZStack {
                                p.ink
                                if across != nil || down != nil {
                                    Path { path in
                                        path.move(to: CGPoint(x: 0, y: 0))
                                        path.addLine(to: CGPoint(x: cell, y: cell))
                                    }
                                    .stroke(theme.onInkColor.opacity(0.45), lineWidth: 1)
                                }
                                if let across {
                                    Text("\(across)")
                                        .font(BrutalistFont.mono(max(9, cell * 0.22), weight: .black))
                                        .foregroundColor(theme.onInkColor)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                                        .padding(3)
                                }
                                if let down {
                                    Text("\(down)")
                                        .font(BrutalistFont.mono(max(9, cell * 0.22), weight: .black))
                                        .foregroundColor(theme.accentColor)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                                        .padding(3)
                                }
                            }
                            .frame(width: cell, height: cell)
                            .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 1))
                        }
                    }
                }
            }
        }
        .frame(width: cell * CGFloat(n))
        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(8)
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
    }
}
