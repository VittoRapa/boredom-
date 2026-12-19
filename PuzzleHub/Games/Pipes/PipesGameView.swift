import SwiftUI
import Combine

// Bitmask: N=1, E=2, S=4, W=8
enum PipeMask {
    static let north = 1
    static let east = 2
    static let south = 4
    static let west = 8

    static func rotateCW(_ mask: Int) -> Int {
        var out = 0
        if (mask & north) != 0 { out |= east }
        if (mask & east) != 0 { out |= south }
        if (mask & south) != 0 { out |= west }
        if (mask & west) != 0 { out |= north }
        return out
    }

    static func rotate(_ mask: Int, times: Int) -> Int {
        var m = mask
        let t = ((times % 4) + 4) % 4
        for _ in 0..<t { m = rotateCW(m) }
        return m
    }

    static func opposite(_ dir: Int) -> Int {
        switch dir {
        case north: return south
        case east: return west
        case south: return north
        default: return east
        }
    }
}

struct PipePuzzle {
    let size: Int
    let solvedMasks: [Int]
    let initialMasks: [Int]
    let sourceIndex: Int

    static func generate(size: Int) -> PipePuzzle {
        let total = size * size
        var masks = [Int](repeating: 0, count: total)
        var visited = [Bool](repeating: false, count: total)
        let source = (size / 2) * size + (size / 2)

        // Randomized DFS spanning tree => unique connected network with zero loops
        var stack: [Int] = [source]
        visited[source] = true
        let dirs: [(dr: Int, dc: Int, bit: Int, opp: Int)] = [
            (-1, 0, PipeMask.north, PipeMask.south),
            (0, 1, PipeMask.east, PipeMask.west),
            (1, 0, PipeMask.south, PipeMask.north),
            (0, -1, PipeMask.west, PipeMask.east)
        ]

        while let cur = stack.last {
            let r = cur / size
            let c = cur % size
            let choices = dirs.compactMap { d -> (Int, Int, Int)? in
                let nr = r + d.dr
                let nc = c + d.dc
                guard nr >= 0 && nr < size && nc >= 0 && nc < size else { return nil }
                let ni = nr * size + nc
                guard !visited[ni] else { return nil }
                return (ni, d.bit, d.opp)
            }.shuffled()

            if let pick = choices.first {
                masks[cur] |= pick.1
                masks[pick.0] |= pick.2
                visited[pick.0] = true
                stack.append(pick.0)
            } else {
                _ = stack.popLast()
            }
        }

        // Scramble rotations (guarantee puzzle isn't already solved)
        var scrambled = masks
        var changed = false
        for i in 0..<total {
            let turns = Int.random(in: 0...3)
            let rot = PipeMask.rotate(masks[i], times: turns)
            if rot != masks[i] { changed = true }
            scrambled[i] = rot
        }
        if !changed {
            scrambled[0] = PipeMask.rotateCW(scrambled[0])
        }

        return PipePuzzle(size: size, solvedMasks: masks, initialMasks: scrambled, sourceIndex: source)
    }
}

final class PipesViewModel: ObservableObject {
    @Published var size: Int = 5
    @Published var puzzle: PipePuzzle
    @Published var masks: [Int] = []
    @Published var energized: Set<Int> = []
    @Published var moves: Int = 0
    @Published var won: Bool = false

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "TUBI // 5x5"
    @Published var statusTitle: String = "COLLEGALI TUTTI ALLA SORGENTE"
    @Published var statusSub: String = "Tocca una tessera per ruotarla di 90°."

    var onWin: (() -> Void)?

    init() {
        let gen = PipePuzzle.generate(size: 5)
        self.puzzle = gen
        self.masks = gen.initialMasks
        recomputeFlow()
    }

    func setSize(_ n: Int) {
        size = n
        newGame()
    }

    func newGame() {
        let gen = PipePuzzle.generate(size: size)
        puzzle = gen
        masks = gen.initialMasks
        moves = 0
        won = false
        recomputeFlow()
        statusKind = .neutral
        statusBadge = "TUBI // \(size)x\(size)"
        statusTitle = "COLLEGALI TUTTI ALLA SORGENTE"
        statusSub = "I tubi attivi si illuminano dal nodo centrale."
    }

    func rotateTile(_ idx: Int) {
        guard !won else { return }
        masks[idx] = PipeMask.rotateCW(masks[idx])
        moves += 1
        Haptics.selection()
        recomputeFlow()
    }

    func hint() {
        guard !won else { return }
        for i in 0..<masks.count where masks[i] != puzzle.solvedMasks[i] {
            masks[i] = puzzle.solvedMasks[i]
            Haptics.medium()
            recomputeFlow()
            statusKind = .info
            statusBadge = "HINT"
            statusTitle = "TESSERA (\(i / size + 1),\(i % size + 1)) ALLINEATA"
            statusSub = "Ruotata nella posizione della soluzione."
            return
        }
    }

    private func recomputeFlow() {
        let n = size
        var lit = Set<Int>([puzzle.sourceIndex])
        var queue = [puzzle.sourceIndex]
        let dirs: [(dr: Int, dc: Int, bit: Int, opp: Int)] = [
            (-1, 0, PipeMask.north, PipeMask.south),
            (0, 1, PipeMask.east, PipeMask.west),
            (1, 0, PipeMask.south, PipeMask.north),
            (0, -1, PipeMask.west, PipeMask.east)
        ]

        var head = 0
        while head < queue.count {
            let cur = queue[head]
            head += 1
            let r = cur / n
            let c = cur % n
            let m = masks[cur]
            for d in dirs where (m & d.bit) != 0 {
                let nr = r + d.dr
                let nc = c + d.dc
                guard nr >= 0 && nr < n && nc >= 0 && nc < n else { continue }
                let ni = nr * n + nc
                if (masks[ni] & d.opp) != 0 && !lit.contains(ni) {
                    lit.insert(ni)
                    queue.append(ni)
                }
            }
        }
        energized = lit

        // Check zero leaks + all connected
        var noLeaks = lit.count == n * n
        if noLeaks {
            for idx in 0..<(n * n) {
                let r = idx / n
                let c = idx % n
                let m = masks[idx]
                for d in dirs where (m & d.bit) != 0 {
                    let nr = r + d.dr
                    let nc = c + d.dc
                    if nr < 0 || nr >= n || nc < 0 || nc >= n {
                        noLeaks = false
                        break
                    }
                    let ni = nr * n + nc
                    if (masks[ni] & d.opp) == 0 {
                        noLeaks = false
                        break
                    }
                }
                if !noLeaks { break }
            }
        }

        if noLeaks && !won {
            won = true
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "RETE COMPLETA"
            statusTitle = "TUTTI I TUBI CONNESSI IN \(moves) MOSSE"
            statusSub = "Nessuna perdita e circuito continuo."
        }
    }
}

struct PipesGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = PipesViewModel()
    @State private var boardWidth: CGFloat = 335

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "PIPE / TUBI", trailingBadge: "\(vm.size)x\(vm.size)") {
                        dismiss()
                    }

                    HStack(spacing: 8) {
                        BrutalistSegmented(
                            options: [(4, "[4x4]"), (5, "[5x5]"), (6, "[6x6]")],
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

                    BrutalistStatStrip(items: [
                        ("ATTIVI", "\(vm.energized.count)/\(vm.size * vm.size)"),
                        ("MOSSE", "\(vm.moves)")
                    ])

                    boardView

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button("HINT") { vm.hint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink))
                            .disabled(vm.won)
                        Button("RIGENERA") {
                            Haptics.light()
                            vm.newGame()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .surface))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .pipes) }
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
                        let mask = vm.masks[idx]
                        let lit = vm.energized.contains(idx)
                        let isSource = idx == vm.puzzle.sourceIndex
                        PipeTileView(
                            mask: mask,
                            lit: lit,
                            isSource: isSource,
                            size: cell,
                            pipeColor: lit ? theme.accentColor : p.ink,
                            bgColor: lit ? theme.accentSoftColor.opacity(0.6) : p.paperAlt.opacity(0.5),
                            borderColor: p.ink.opacity(0.35)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            vm.rotateTile(idx)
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

private struct PipeTileView: View {
    let mask: Int
    let lit: Bool
    let isSource: Bool
    let size: CGFloat
    let pipeColor: Color
    let bgColor: Color
    let borderColor: Color

    var body: some View {
        let arm = max(8, size * 0.24)
        let half = size * 0.5

        ZStack {
            Rectangle().fill(bgColor)
            if (mask & PipeMask.north) != 0 {
                Rectangle().fill(pipeColor)
                    .frame(width: arm, height: half)
                    .offset(y: -half * 0.5)
            }
            if (mask & PipeMask.south) != 0 {
                Rectangle().fill(pipeColor)
                    .frame(width: arm, height: half)
                    .offset(y: half * 0.5)
            }
            if (mask & PipeMask.west) != 0 {
                Rectangle().fill(pipeColor)
                    .frame(width: half, height: arm)
                    .offset(x: -half * 0.5)
            }
            if (mask & PipeMask.east) != 0 {
                Rectangle().fill(pipeColor)
                    .frame(width: half, height: arm)
                    .offset(x: half * 0.5)
            }
            Rectangle()
                .fill(pipeColor)
                .frame(width: arm, height: arm)

            if isSource {
                Circle()
                    .fill(Color.white)
                    .frame(width: size * 0.34, height: size * 0.34)
                    .overlay(Circle().strokeBorder(pipeColor, lineWidth: 3))
            }
        }
        .frame(width: size, height: size)
        .overlay(Rectangle().strokeBorder(borderColor, lineWidth: 0.75))
    }
}
