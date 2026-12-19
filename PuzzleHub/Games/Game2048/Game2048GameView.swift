import SwiftUI
import Combine

enum Game2048Mode: String, CaseIterable, Identifiable {
    case classic = "4x4"
    case rect = "3x5"
    case fib = "FIBONACCI"

    var id: String { rawValue }
    var rows: Int { self == .rect ? 5 : 4 }
    var cols: Int { self == .rect ? 3 : 4 }
    var target: Int { self == .fib ? 610 : 2048 }
}

enum SwipeDir {
    case left, right, up, down
}

final class Game2048ViewModel: ObservableObject {
    @Published var mode: Game2048Mode = .classic
    @Published var grid: [Int] = []
    @Published var score: Int = 0
    @Published var bestScore: Int = 0
    @Published var history: [(grid: [Int], score: Int)] = []
    @Published var won: Bool = false
    @Published var gameOver: Bool = false

    private let defaults = UserDefaults.standard
    var onWin: (() -> Void)?

    init() {
        reset()
    }

    private var bestKey: String { "boredom.2048.best.\(mode.rawValue)" }

    func setMode(_ next: Game2048Mode) {
        guard mode != next else { return }
        mode = next
        reset()
    }

    func reset() {
        grid = [Int](repeating: 0, count: mode.rows * mode.cols)
        score = 0
        bestScore = defaults.integer(forKey: bestKey)
        history = []
        won = false
        gameOver = false
        spawnTile()
        spawnTile()
    }

    func undo() {
        guard let prev = history.popLast() else { return }
        grid = prev.grid
        score = prev.score
        gameOver = false
        Haptics.light()
    }

    private func fibMergeResult(_ a: Int, _ b: Int) -> Int? {
        if a == 1 && b == 1 { return 2 }
        let fibs = [1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233, 377, 610, 987, 1597, 2584, 4181]
        for i in 0..<(fibs.count - 1) {
            if (a == fibs[i] && b == fibs[i + 1]) || (a == fibs[i + 1] && b == fibs[i]) {
                return a + b
            }
        }
        return nil
    }

    private func collapse(_ line: [Int]) -> (result: [Int], gained: Int) {
        let vals = line.filter { $0 != 0 }
        var out: [Int] = []
        var gained = 0
        var i = 0
        while i < vals.count {
            if i + 1 < vals.count {
                if mode == .fib, let m = fibMergeResult(vals[i], vals[i + 1]) {
                    out.append(m)
                    gained += m
                    i += 2
                    continue
                } else if mode != .fib && vals[i] == vals[i + 1] {
                    let m = vals[i] * 2
                    out.append(m)
                    gained += m
                    i += 2
                    continue
                }
            }
            out.append(vals[i])
            i += 1
        }
        while out.count < line.count { out.append(0) }
        return (out, gained)
    }

    func move(_ dir: SwipeDir) {
        guard !gameOver else { return }
        let rows = mode.rows
        let cols = mode.cols
        var next = grid
        var gained = 0

        switch dir {
        case .left, .right:
            for r in 0..<rows {
                var line = (0..<cols).map { grid[r * cols + $0] }
                if dir == .right { line.reverse() }
                let res = collapse(line)
                gained += res.gained
                let finalLine = dir == .right ? res.result.reversed() : res.result
                for c in 0..<cols { next[r * cols + c] = finalLine[c] }
            }
        case .up, .down:
            for c in 0..<cols {
                var line = (0..<rows).map { grid[$0 * cols + c] }
                if dir == .down { line.reverse() }
                let res = collapse(line)
                gained += res.gained
                let finalLine = dir == .down ? res.result.reversed() : res.result
                for r in 0..<rows { next[r * cols + c] = finalLine[r] }
            }
        }

        guard next != grid else { return }
        history.append((grid, score))
        if history.count > 20 { history.removeFirst() }
        grid = next
        score += gained
        if score > bestScore {
            bestScore = score
            defaults.set(bestScore, forKey: bestKey)
        }
        spawnTile()
        Haptics.light()

        if !won && grid.contains(where: { $0 >= mode.target }) {
            won = true
            Haptics.success()
            onWin?()
        }
        if !canMove() {
            gameOver = true
            Haptics.error()
        }
    }

    private func spawnTile() {
        let empties = (0..<grid.count).filter { grid[$0] == 0 }
        guard let pick = empties.randomElement() else { return }
        if mode == .fib {
            grid[pick] = Double.random(in: 0...1) < 0.8 ? 1 : 2
        } else {
            grid[pick] = Double.random(in: 0...1) < 0.9 ? 2 : 4
        }
    }

    private func canMove() -> Bool {
        if grid.contains(0) { return true }
        let rows = mode.rows
        let cols = mode.cols
        for r in 0..<rows {
            for c in 0..<cols {
                let v = grid[r * cols + c]
                if c + 1 < cols {
                    let right = grid[r * cols + c + 1]
                    if mode == .fib ? (fibMergeResult(v, right) != nil) : (v == right) { return true }
                }
                if r + 1 < rows {
                    let down = grid[(r + 1) * cols + c]
                    if mode == .fib ? (fibMergeResult(v, down) != nil) : (v == down) { return true }
                }
            }
        }
        return false
    }
}

struct Game2048GameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = Game2048ViewModel()
    @State private var boardWidth: CGFloat = 320

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "2048 TWIST", trailingBadge: vm.mode.rawValue) {
                        dismiss()
                    }

                    BrutalistSegmented(
                        options: Game2048Mode.allCases.map { ($0, "[\($0.rawValue)]") },
                        selection: Binding(get: { vm.mode }, set: { vm.setMode($0) })
                    )

                    BrutalistStatStrip(items: [
                        ("PUNTI", "\(vm.score)"),
                        ("RECORD", "\(vm.bestScore)"),
                        ("TARGET", "\(vm.mode.target)")
                    ])

                    boardView

                    dpadControls

                    BrutalistStatusBox(
                        kind: vm.gameOver ? .error : (vm.won ? .success : .neutral),
                        badge: vm.gameOver ? "FINE PARTITA" : (vm.won ? "TARGET RAGGIUNTO" : "REGOLA"),
                        title: vm.gameOver ? "NESSUNA MOSSA DISPONIBILE" : (vm.won ? "\(vm.mode.target) RAGGIUNTO!" : (vm.mode == .fib ? "FONDI NUMERI DI FIBONACCI" : "FONDI TESSERE UGUALI")),
                        subtitle: vm.mode == .fib ? "1+1=2, 1+2=3, 2+3=5, 3+5=8..." : "Trascina in una direzione oppure usa i tasti freccia."
                    )

                    HStack(spacing: 8) {
                        Button("ANNULLA") { vm.undo() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface))
                            .disabled(vm.history.isEmpty)
                        Button("NUOVA") {
                            Haptics.light()
                            vm.reset()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .accent))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .game2048) }
        }
    }

    private var boardView: some View {
        let p = theme.palette
        let rows = vm.mode.rows
        let cols = vm.mode.cols
        let gap: CGFloat = 6
        let maxTile = vm.mode == .rect ? 68.0 : 80.0
        let tile = min(maxTile, max(44, floor((boardWidth - gap * CGFloat(cols - 1)) / CGFloat(cols))))

        return VStack(spacing: gap) {
            ForEach(0..<rows, id: \.self) { r in
                HStack(spacing: gap) {
                    ForEach(0..<cols, id: \.self) { c in
                        let val = vm.grid[r * cols + c]
                        tileView(val, size: tile)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(10)
        .brutalistBox(fill: p.paperAlt, border: p.ink, lineWidth: 2)
        .contentShape(Rectangle())
        .highPriorityGesture(
            DragGesture(minimumDistance: 18)
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    if abs(dx) > abs(dy) {
                        vm.move(dx > 0 ? .right : .left)
                    } else {
                        vm.move(dy > 0 ? .down : .up)
                    }
                }
        )
    }

    private func tileView(_ val: Int, size: CGFloat) -> some View {
        let p = theme.palette
        let isHigh = val >= 64
        let isMax = val >= 512
        let bg: Color = {
            if val == 0 { return p.surface.opacity(0.45) }
            if isMax { return theme.accentColor }
            if isHigh { return p.ink }
            if val >= 16 { return theme.accentSoftColor }
            return p.surface
        }()
        let fg: Color = {
            if isMax { return theme.onAccentColor }
            if isHigh { return theme.onInkColor }
            return p.ink
        }()

        return ZStack {
            Rectangle().fill(bg)
            if val > 0 {
                Text("\(val)")
                    .font(BrutalistFont.mono(val >= 1000 ? size * 0.28 : size * 0.36, weight: .black))
                    .foregroundColor(fg)
                    .minimumScaleFactor(0.6)
            }
        }
        .frame(width: size, height: size)
        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: val > 0 ? 2 : 1))
    }

    private var dpadControls: some View {
        HStack(spacing: 6) {
            Button("←") { vm.move(.left) }.buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 42, fontSize: 16))
            Button("↑") { vm.move(.up) }.buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 42, fontSize: 16))
            Button("↓") { vm.move(.down) }.buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 42, fontSize: 16))
            Button("→") { vm.move(.right) }.buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 42, fontSize: 16))
        }
    }
}
