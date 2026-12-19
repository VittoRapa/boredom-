import SwiftUI
import Combine

struct NonogramLevel: Identifiable {
    let id = UUID()
    let title: String
    let size: Int
    let grid: [[Int]]

    static func clues(for line: [Int]) -> [Int] {
        var res: [Int] = []
        var run = 0
        for v in line {
            if v == 1 {
                run += 1
            } else if run > 0 {
                res.append(run)
                run = 0
            }
        }
        if run > 0 { res.append(run) }
        return res.isEmpty ? [0] : res
    }

    var rowClues: [[Int]] { grid.map { Self.clues(for: $0) } }
    var colClues: [[Int]] {
        (0..<size).map { c in Self.clues(for: grid.map { $0[c] }) }
    }

    static let library: [NonogramLevel] = [
        NonogramLevel(title: "CUORE", size: 5, grid: [
            [0,1,0,1,0],
            [1,1,1,1,1],
            [1,1,1,1,1],
            [0,1,1,1,0],
            [0,0,1,0,0]
        ]),
        NonogramLevel(title: "CASA", size: 5, grid: [
            [0,0,1,0,0],
            [0,1,1,1,0],
            [1,1,1,1,1],
            [0,1,0,1,0],
            [0,1,1,1,0]
        ]),
        NonogramLevel(title: "SPADA", size: 5, grid: [
            [0,0,0,1,1],
            [0,0,1,1,0],
            [0,1,1,0,0],
            [1,1,0,0,0],
            [1,0,1,0,0]
        ]),
        NonogramLevel(title: "ALBERO", size: 7, grid: [
            [0,0,0,1,0,0,0],
            [0,0,1,1,1,0,0],
            [0,1,1,1,1,1,0],
            [0,0,1,1,1,0,0],
            [1,1,1,1,1,1,1],
            [0,0,0,1,0,0,0],
            [0,0,1,1,1,0,0]
        ]),
        NonogramLevel(title: "GATTO", size: 7, grid: [
            [1,0,0,0,0,0,1],
            [1,1,0,0,0,1,1],
            [1,1,1,1,1,1,1],
            [1,0,1,1,1,0,1],
            [1,1,1,0,1,1,1],
            [0,1,1,1,1,1,0],
            [0,0,1,1,1,0,0]
        ]),
        NonogramLevel(title: "TESCHIO", size: 7, grid: [
            [0,1,1,1,1,1,0],
            [1,1,1,1,1,1,1],
            [1,0,1,1,1,0,1],
            [1,1,1,0,1,1,1],
            [0,1,1,1,1,1,0],
            [0,1,0,1,0,1,0],
            [0,1,1,1,1,1,0]
        ])
    ]

    static func random(size: Int) -> NonogramLevel {
        var g = [[Int]]()
        for _ in 0..<size {
            var row: [Int] = []
            for _ in 0..<size {
                row.append(Double.random(in: 0...1) < 0.56 ? 1 : 0)
            }
            g.append(row)
        }
        if g.flatMap({ $0 }).reduce(0, +) < size {
            g[size / 2][size / 2] = 1
        }
        return NonogramLevel(title: "RANDOM \(size)x\(size)", size: size, grid: g)
    }
}

enum NonoCellState: Int {
    case empty = 0
    case filled = 1
    case crossed = 2
}

final class NonogramViewModel: ObservableObject {
    @Published var levelIndex: Int = 0
    @Published var level: NonogramLevel = NonogramLevel.library[0]
    @Published var board: [NonoCellState] = []
    @Published var crossMode: Bool = false
    @Published var won: Bool = false

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "PICROSS // CUORE"
    @Published var statusTitle: String = "RIVELA IL DISEGNO"
    @Published var statusSub: String = "I numeri indicano i blocchi consecutivi da riempire."

    var onWin: (() -> Void)?

    init() {
        load(NonogramLevel.library[0])
    }

    func load(_ next: NonogramLevel) {
        level = next
        board = [NonoCellState](repeating: .empty, count: next.size * next.size)
        won = false
        statusKind = .neutral
        statusBadge = "PICROSS // \(next.title)"
        statusTitle = "RIVELA IL DISEGNO"
        statusSub = "Tocca per riempire o segnare X. Pressione prolungata mette/toglie X."
    }

    func selectPreset(_ idx: Int) {
        levelIndex = idx
        load(NonogramLevel.library[idx])
    }

    func generateRandom(size: Int) {
        load(NonogramLevel.random(size: size))
    }

    func tapCell(r: Int, c: Int) {
        guard !won else { return }
        let idx = r * level.size + c
        let target: NonoCellState = crossMode ? .crossed : .filled
        board[idx] = (board[idx] == target) ? .empty : target
        Haptics.light()
        checkWin()
    }

    func toggleCross(r: Int, c: Int) {
        guard !won else { return }
        let idx = r * level.size + c
        board[idx] = (board[idx] == .crossed) ? .empty : .crossed
        Haptics.selection()
    }

    func rowSolved(_ r: Int) -> Bool {
        let n = level.size
        let line = (0..<n).map { board[r * n + $0] == .filled ? 1 : 0 }
        return NonogramLevel.clues(for: line) == level.rowClues[r]
    }

    func colSolved(_ c: Int) -> Bool {
        let n = level.size
        let line = (0..<n).map { board[$0 * n + c] == .filled ? 1 : 0 }
        return NonogramLevel.clues(for: line) == level.colClues[c]
    }

    func hint() {
        guard !won else { return }
        let n = level.size
        for r in 0..<n {
            for c in 0..<n {
                let idx = r * n + c
                let shouldFill = level.grid[r][c] == 1
                if shouldFill && board[idx] != .filled {
                    board[idx] = .filled
                    Haptics.selection()
                    statusKind = .info
                    statusBadge = "HINT"
                    statusTitle = "RIEMPI (\(r + 1),\(c + 1))"
                    statusSub = "Cella corretta aggiunta dalla soluzione."
                    checkWin()
                    return
                }
                if !shouldFill && board[idx] == .filled {
                    board[idx] = .crossed
                    Haptics.selection()
                    statusKind = .warning
                    statusBadge = "HINT // CORREZIONE"
                    statusTitle = "TOLTO ERRORE IN (\(r + 1),\(c + 1))"
                    statusSub = "Quella casella doveva restare vuota."
                    checkWin()
                    return
                }
            }
        }
    }

    private func checkWin() {
        let n = level.size
        let okRows = (0..<n).allSatisfy { rowSolved($0) }
        let okCols = (0..<n).allSatisfy { colSolved($0) }
        if okRows && okCols {
            won = true
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "COMPLETATO // \(level.title)"
            statusTitle = "DISEGNO RIVELATO!"
            statusSub = "Tutti i vincoli di riga e colonna rispettati."
        }
    }
}

struct NonogramGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = NonogramViewModel()
    @State private var boardWidth: CGFloat = 335

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "NONOGRAM", trailingBadge: "\(vm.level.size)x\(vm.level.size)") {
                        dismiss()
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(NonogramLevel.library.enumerated()), id: \.offset) { idx, lvl in
                                let active = vm.level.title == lvl.title
                                Button {
                                    Haptics.selection()
                                    vm.selectPreset(idx)
                                } label: {
                                    Text("\(lvl.title) (\(lvl.size))")
                                        .font(BrutalistFont.mono(10, weight: .bold))
                                        .foregroundColor(active ? theme.onInkColor : theme.palette.ink)
                                        .padding(.horizontal, 8)
                                        .frame(minHeight: 36)
                                        .background(active ? theme.palette.ink : theme.palette.surface)
                                        .overlay(Rectangle().strokeBorder(theme.palette.ink, lineWidth: 1.5))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    boardCard

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button(vm.crossMode ? "[SEGNO: X VUOTO]" : "[SEGNO: RIEMPI]") {
                            Haptics.selection()
                            vm.crossMode.toggle()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: vm.crossMode ? .alt : .ink, fontSize: 11))

                        Button("HINT") { vm.hint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface))
                            .frame(width: 96)
                            .disabled(vm.won)
                    }

                    HStack(spacing: 8) {
                        Button("RANDOM 5x5") { vm.generateRandom(size: 5) }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 40, fontSize: 11))
                        Button("RANDOM 7x7") { vm.generateRandom(size: 7) }
                            .buttonStyle(BrutalistButtonStyle(variant: .accent, minHeight: 40, fontSize: 11))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .nonogram) }
        }
    }

    private var boardCard: some View {
        let p = theme.palette
        let n = vm.level.size
        let rowClueW: CGFloat = 58
        let colClueH: CGFloat = 56
        let cell = max(26, floor((boardWidth - rowClueW) / CGFloat(n)))

        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                Color.clear.frame(width: rowClueW, height: colClueH)
                ForEach(0..<n, id: \.self) { c in
                    let done = vm.colSolved(c)
                    VStack(spacing: 1) {
                        Spacer(minLength: 0)
                        ForEach(Array(vm.level.colClues[c].enumerated()), id: \.offset) { _, num in
                            Text("\(num)")
                                .font(BrutalistFont.mono(10, weight: .bold))
                                .foregroundColor(done ? p.success : p.ink)
                        }
                    }
                    .padding(.bottom, 3)
                    .frame(width: cell, height: colClueH)
                    .background(done ? p.successSoft.opacity(0.6) : p.paperAlt.opacity(0.65))
                    .overlay(Rectangle().strokeBorder(p.ink.opacity(0.25), lineWidth: 0.75))
                }
            }

            ForEach(0..<n, id: \.self) { r in
                let done = vm.rowSolved(r)
                HStack(spacing: 0) {
                    HStack(spacing: 4) {
                        Spacer(minLength: 0)
                        ForEach(Array(vm.level.rowClues[r].enumerated()), id: \.offset) { _, num in
                            Text("\(num)")
                                .font(BrutalistFont.mono(10, weight: .bold))
                                .foregroundColor(done ? p.success : p.ink)
                        }
                    }
                    .padding(.trailing, 5)
                    .frame(width: rowClueW, height: cell)
                    .background(done ? p.successSoft.opacity(0.6) : p.paperAlt.opacity(0.65))
                    .overlay(Rectangle().strokeBorder(p.ink.opacity(0.25), lineWidth: 0.75))

                    ForEach(0..<n, id: \.self) { c in
                        let st = vm.board[r * n + c]
                        ZStack {
                            st == .filled ? p.ink : p.surface
                            if st == .crossed {
                                Text("×")
                                    .font(BrutalistFont.mono(cell * 0.55, weight: .bold))
                                    .foregroundColor(theme.accentColor)
                            }
                        }
                        .frame(width: cell, height: cell)
                        .overlay(Rectangle().strokeBorder(p.ink.opacity(0.45), lineWidth: 1))
                        .contentShape(Rectangle())
                        .onTapGesture {
                            vm.tapCell(r: r, c: c)
                        }
                        .onLongPressGesture(minimumDuration: 0.3) {
                            vm.toggleCross(r: r, c: c)
                        }
                    }
                }
            }
        }
        .frame(width: rowClueW + cell * CGFloat(n))
        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(8)
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
    }
}
