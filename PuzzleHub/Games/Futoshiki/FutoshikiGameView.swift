import SwiftUI
import Combine

struct FutoshikiConstraint: Equatable, Hashable {
    let a: Int // smaller cell index
    let b: Int // larger cell index (solution[a] < solution[b])
}

struct FutoshikiPuzzle {
    let size: Int
    let solution: [Int]
    let givens: [Bool]
    let constraints: [FutoshikiConstraint]

    static func generate(size: Int) -> FutoshikiPuzzle {
        var grid = [Int](repeating: 0, count: size * size)
        func fill(_ pos: Int) -> Bool {
            if pos == size * size { return true }
            let r = pos / size
            let c = pos % size
            for v in Array(1...size).shuffled() {
                var ok = true
                for i in 0..<size {
                    if grid[r * size + i] == v || grid[i * size + c] == v {
                        ok = false
                        break
                    }
                }
                if !ok { continue }
                grid[pos] = v
                if fill(pos + 1) { return true }
                grid[pos] = 0
            }
            return false
        }
        _ = fill(0)

        var allEdges: [FutoshikiConstraint] = []
        for r in 0..<size {
            for c in 0..<size {
                let idx = r * size + c
                if c + 1 < size {
                    let right = idx + 1
                    allEdges.append(grid[idx] < grid[right] ? FutoshikiConstraint(a: idx, b: right) : FutoshikiConstraint(a: right, b: idx))
                }
                if r + 1 < size {
                    let down = idx + size
                    allEdges.append(grid[idx] < grid[down] ? FutoshikiConstraint(a: idx, b: down) : FutoshikiConstraint(a: down, b: idx))
                }
            }
        }
        allEdges.shuffle()
        let pickedConstraints = Array(allEdges.prefix(size == 4 ? 5 : 8))
        var givens = [Bool](repeating: false, count: size * size)
        for idx in Array(0..<(size * size)).shuffled().prefix(size == 4 ? 4 : 6) {
            givens[idx] = true
        }
        return FutoshikiPuzzle(size: size, solution: grid, givens: givens, constraints: pickedConstraints)
    }
}

final class FutoshikiViewModel: ObservableObject {
    @Published var size: Int = 4
    @Published var puzzle: FutoshikiPuzzle = FutoshikiPuzzle.generate(size: 4)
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
        let p = FutoshikiPuzzle.generate(size: size)
        puzzle = p
        board = (0..<(size * size)).map { p.givens[$0] ? p.solution[$0] : 0 }
        selected = nil
        won = false
    }

    func enter(_ d: Int) {
        guard let sel = selected, !won, !puzzle.givens[sel] else { return }
        board[sel] = d
        Haptics.light()
        if !board.contains(0) && !(0..<board.count).contains(where: { hasConflict(at: $0) }) {
            won = true
            Haptics.success()
            onWin?()
        }
    }

    func clear() {
        guard let sel = selected, !won, !puzzle.givens[sel] else { return }
        board[sel] = 0
        Haptics.light()
    }

    func hint() {
        guard !won else { return }
        guard let idx = (0..<board.count).first(where: { !puzzle.givens[$0] && board[$0] != puzzle.solution[$0] }) else { return }
        board[idx] = puzzle.solution[idx]
        selected = idx
        Haptics.selection()
        if !board.contains(0) && !(0..<board.count).contains(where: { hasConflict(at: $0) }) {
            won = true
            Haptics.success()
            onWin?()
        }
    }

    func hSign(r: Int, c: Int) -> String? {
        let left = r * size + c
        let right = left + 1
        if puzzle.constraints.contains(FutoshikiConstraint(a: left, b: right)) { return "<" }
        if puzzle.constraints.contains(FutoshikiConstraint(a: right, b: left)) { return ">" }
        return nil
    }

    func vSign(r: Int, c: Int) -> String? {
        let top = r * size + c
        let bot = top + size
        if puzzle.constraints.contains(FutoshikiConstraint(a: top, b: bot)) { return "∧" }
        if puzzle.constraints.contains(FutoshikiConstraint(a: bot, b: top)) { return "∨" }
        return nil
    }

    func hasConflict(at idx: Int) -> Bool {
        let val = board[idx]
        guard val != 0 else { return false }
        let r = idx / size
        let c = idx % size
        for i in 0..<size {
            if i != c && board[r * size + i] == val { return true }
            if i != r && board[i * size + c] == val { return true }
        }
        for con in puzzle.constraints {
            if (con.a == idx || con.b == idx) && board[con.a] != 0 && board[con.b] != 0 {
                if board[con.a] >= board[con.b] { return true }
            }
        }
        return false
    }
}

struct FutoshikiGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = FutoshikiViewModel()
    @State private var boardWidth: CGFloat = 330

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "FUTOSHIKI", trailingBadge: "\(vm.size)x\(vm.size)") {
                        dismiss()
                    }

                    HStack(spacing: 8) {
                        BrutalistSegmented(
                            options: [(4, "[4x4]"), (5, "[5x5]")],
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

                    HStack(spacing: 6) {
                        ForEach(1...vm.size, id: \.self) { d in
                            Button("\(d)") { vm.enter(d) }
                                .buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 44, fontSize: 16))
                        }
                    }

                    BrutalistStatusBox(
                        kind: vm.won ? .success : .neutral,
                        badge: vm.won ? "RISOLTO" : "DISUGUAGLIANZE",
                        title: vm.won ? "FUTOSHIKI COMPLETATO!" : "RISPETTA < > ∧ ∨",
                        subtitle: "Ogni riga e colonna contiene 1..\(vm.size) senza ripetizioni."
                    )

                    HStack(spacing: 8) {
                        Button("CANCELLA") { vm.clear() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface))
                        Button("HINT") { vm.hint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink))
                            .disabled(vm.won)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .futoshiki) }
        }
    }

    private var boardView: some View {
        let p = theme.palette
        let n = vm.size
        let gap: CGFloat = 20
        let cell = max(40, floor((boardWidth - gap * CGFloat(n - 1)) / CGFloat(n)))

        return VStack(spacing: 0) {
            ForEach(0..<n, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<n, id: \.self) { c in
                        let idx = r * n + c
                        let val = vm.board[idx]
                        let given = vm.puzzle.givens[idx]
                        let conflict = vm.hasConflict(at: idx)
                        let sel = vm.selected == idx

                        ZStack {
                            sel ? theme.accentSoftColor : (conflict ? theme.accentColor.opacity(0.25) : p.surface)
                            if val != 0 {
                                Text("\(val)")
                                    .font(BrutalistFont.mono(cell * 0.44, weight: given ? .black : .bold))
                                    .foregroundColor(conflict ? theme.accentColor : (given ? p.ink : p.info))
                            }
                        }
                        .frame(width: cell, height: cell)
                        .overlay(Rectangle().strokeBorder(sel ? theme.accentColor : p.ink, lineWidth: sel ? 2.5 : 2))
                        .contentShape(Rectangle())
                        .onTapGesture {
                            vm.selected = idx
                            Haptics.selection()
                        }

                        if c < n - 1 {
                            Text(vm.hSign(r: r, c: c) ?? "")
                                .font(BrutalistFont.mono(15, weight: .black))
                                .foregroundColor(theme.accentColor)
                                .frame(width: gap, height: cell)
                        }
                    }
                }
                if r < n - 1 {
                    HStack(spacing: 0) {
                        ForEach(0..<n, id: \.self) { c in
                            Text(vm.vSign(r: r, c: c) ?? "")
                                .font(BrutalistFont.mono(14, weight: .black))
                                .foregroundColor(theme.accentColor)
                                .frame(width: cell, height: gap)
                            if c < n - 1 {
                                Color.clear.frame(width: gap, height: gap)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(10)
        .brutalistBox(fill: p.paperAlt.opacity(0.55), border: p.ink, lineWidth: 2)
    }
}
