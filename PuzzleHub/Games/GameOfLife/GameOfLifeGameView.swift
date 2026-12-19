import SwiftUI
import Combine

struct GoLPuzzle {
    let size: Int
    let steps: Int
    let fixedBase: Set<Int>
    let solutionAdditions: Set<Int>
    let targetState: Set<Int>
    let budget: Int

    static func step(_ alive: Set<Int>, size: Int) -> Set<Int> {
        var next = Set<Int>()
        for r in 0..<size {
            for c in 0..<size {
                var n = 0
                for dr in -1...1 {
                    for dc in -1...1 {
                        if dr == 0 && dc == 0 { continue }
                        let nr = r + dr
                        let nc = c + dc
                        if nr >= 0 && nr < size && nc >= 0 && nc < size && alive.contains(nr * size + nc) {
                            n += 1
                        }
                    }
                }
                let idx = r * size + c
                let isAlive = alive.contains(idx)
                if (isAlive && (n == 2 || n == 3)) || (!isAlive && n == 3) {
                    next.insert(idx)
                }
            }
        }
        return next
    }

    static func simulate(_ start: Set<Int>, size: Int, steps: Int) -> Set<Int> {
        var cur = start
        for _ in 0..<steps {
            cur = step(cur, size: size)
        }
        return cur
    }

    static func generate(steps: Int) -> GoLPuzzle {
        let size = 6
        let budget = steps == 1 ? 2 : 3

        for _ in 0..<80 {
            // Seed a sparse interior base (3..5 cells)
            let interior = (1..<(size - 1)).flatMap { r in (1..<(size - 1)).map { r * size + $0 } }.shuffled()
            let baseCount = Int.random(in: 3...5)
            let base = Set(interior.prefix(baseCount))
            let rem = Array(interior.dropFirst(baseCount)).shuffled()
            let additions = Set(rem.prefix(budget))
            let fullStart = base.union(additions)
            let target = simulate(fullStart, size: size, steps: steps)
            let baseOnlyTarget = simulate(base, size: size, steps: steps)

            // Ensure player MUST add cells (target differs from base-only evolution!)
            if !target.isEmpty && target != baseOnlyTarget && target.count >= 3 {
                return GoLPuzzle(
                    size: size,
                    steps: steps,
                    fixedBase: base,
                    solutionAdditions: additions,
                    targetState: target,
                    budget: budget
                )
            }
        }

        // Guaranteed classic Blinker formation (vertical bar -> horizontal bar after 1 step)
        let base = Set([15, 21]) // (2,3), (3,3)
        let add = Set([27])      // (4,3)
        let target = simulate(base.union(add), size: size, steps: steps)
        return GoLPuzzle(size: size, steps: steps, fixedBase: base, solutionAdditions: add, targetState: target, budget: 1)
    }
}

final class GameOfLifeViewModel: ObservableObject {
    @Published var stepsTarget: Int = 1
    @Published var puzzle: GoLPuzzle = GoLPuzzle.generate(steps: 1)
    @Published var playerCells: Set<Int> = []
    @Published var previewState: Set<Int>? = nil
    @Published var currentSimStep: Int = 0
    @Published var won: Bool = false

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "LIFE // B3/S23"
    @Published var statusTitle: String = "RAGGIUNGI IL PATTERN TARGET"
    @Published var statusSub: String = "Piazza le celle necessarie e premi SIMULA."

    var onWin: (() -> Void)?

    func setSteps(_ s: Int) {
        stepsTarget = s
        newPuzzle()
    }

    func newPuzzle() {
        let p = GoLPuzzle.generate(steps: stepsTarget)
        puzzle = p
        playerCells = []
        previewState = nil
        currentSimStep = 0
        won = false
        statusKind = .neutral
        statusBadge = "LIFE // +\(p.steps) STEP"
        statusTitle = "PIAZZA FINO A \(p.budget) CELLE"
        statusSub = "I contorni rossi tratteggiati mostrano il target finale dopo \(p.steps) step (B3/S23)."
    }

    func toggleCell(_ idx: Int) {
        guard !won else { return }
        if previewState != nil {
            previewState = nil
            currentSimStep = 0
        }
        if puzzle.fixedBase.contains(idx) { return }
        if playerCells.contains(idx) {
            playerCells.remove(idx)
            Haptics.light()
        } else if playerCells.count < puzzle.budget {
            playerCells.insert(idx)
            Haptics.selection()
        } else {
            Haptics.error()
            statusKind = .warning
            statusBadge = "BUDGET PIENO"
            statusTitle = "MASSIMO \(puzzle.budget) CELLE"
            statusSub = "Tocca una cella piazzata per rimuoverla."
        }
    }

    func stepForward() {
        let start = previewState ?? puzzle.fixedBase.union(playerCells)
        let next = GoLPuzzle.step(start, size: puzzle.size)
        previewState = next
        currentSimStep += 1
        Haptics.light()
        evaluateIfAtTarget()
    }

    func simulateToTarget() {
        let start = puzzle.fixedBase.union(playerCells)
        previewState = GoLPuzzle.simulate(start, size: puzzle.size, steps: puzzle.steps)
        currentSimStep = puzzle.steps
        evaluateIfAtTarget()
    }

    func resetSim() {
        previewState = nil
        currentSimStep = 0
    }

    func hint() {
        guard !won else { return }
        previewState = nil
        currentSimStep = 0
        if let missing = puzzle.solutionAdditions.subtracting(playerCells).first {
            if playerCells.count >= puzzle.budget, let wrong = playerCells.subtracting(puzzle.solutionAdditions).first {
                playerCells.remove(wrong)
            }
            playerCells.insert(missing)
            Haptics.selection()
            statusKind = .info
            statusBadge = "HINT"
            statusTitle = "CELLA (\(missing / puzzle.size + 1),\(missing % puzzle.size + 1)) AGGIUNTA"
            statusSub = "Aggiunta dalla configurazione iniziale risolutiva."
        }
    }

    private func evaluateIfAtTarget() {
        guard let state = previewState else { return }
        if currentSimStep == puzzle.steps && state == puzzle.targetState {
            won = true
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "RISOLTO // +\(puzzle.steps) STEP"
            statusTitle = "PATTERN TARGET OTTENUTO!"
            statusSub = "Evoluzione esatta secondo Conway (B3/S23)."
        } else if currentSimStep == puzzle.steps {
            Haptics.error()
            let diff = state.symmetricDifference(puzzle.targetState).count
            statusKind = .error
            statusBadge = "DIVERSO (\(diff) CELLE)"
            statusTitle = "NON COINCIDE COL TARGET"
            statusSub = "Torna allo step 0 e modifica le celle piazzate."
        }
    }
}

struct GameOfLifeGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = GameOfLifeViewModel()
    @State private var boardWidth: CGFloat = 330

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "GAME OF LIFE", trailingBadge: "+\(vm.puzzle.steps) STEP") {
                        dismiss()
                    }

                    HStack(spacing: 8) {
                        BrutalistSegmented(
                            options: [(1, "[1 STEP]"), (2, "[2 STEP]"), (3, "[3 STEP]")],
                            selection: Binding(get: { vm.stepsTarget }, set: { vm.setSteps($0) }),
                            height: 44
                        )
                        Button("NUOVA") {
                            Haptics.light()
                            vm.newPuzzle()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .accent))
                        .frame(width: 96)
                    }

                    BrutalistStatStrip(items: [
                        ("CELLE", "\(vm.playerCells.count)/\(vm.puzzle.budget)"),
                        ("STEP", "\(vm.currentSimStep)/\(vm.puzzle.steps)"),
                        ("TARGET", "\(vm.puzzle.targetState.count)")
                    ])

                    boardView

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button("STEP +1") { vm.stepForward() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface))
                        Button("SIMULA \(vm.puzzle.steps)") { vm.simulateToTarget() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink))
                    }

                    HStack(spacing: 8) {
                        Button("TORNA A 0") {
                            Haptics.light()
                            vm.resetSim()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .alt))
                        .disabled(vm.previewState == nil)

                        Button("HINT") { vm.hint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface))
                            .disabled(vm.won)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .gameOfLife) }
        }
    }

    private var boardView: some View {
        let p = theme.palette
        let n = vm.puzzle.size
        let cell = max(40, floor(boardWidth / CGFloat(n)))
        let shownAlive = vm.previewState ?? vm.puzzle.fixedBase.union(vm.playerCells)

        return VStack(spacing: 0) {
            ForEach(0..<n, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<n, id: \.self) { c in
                        let idx = r * n + c
                        let alive = shownAlive.contains(idx)
                        let isFixed = vm.previewState == nil && vm.puzzle.fixedBase.contains(idx)
                        let isPlayer = vm.previewState == nil && vm.playerCells.contains(idx)
                        let isTarget = vm.puzzle.targetState.contains(idx)

                        ZStack {
                            if isFixed {
                                p.ink
                            } else if isPlayer {
                                theme.accentColor
                            } else if alive {
                                p.success
                            } else {
                                p.surface
                            }

                            if isTarget {
                                Rectangle()
                                    .strokeBorder(
                                        theme.accentColor,
                                        style: StrokeStyle(lineWidth: 2.5, dash: [4, 2])
                                    )
                                    .padding(4)
                            }
                            if isFixed {
                                Rectangle()
                                    .fill(theme.onInkColor.opacity(0.65))
                                    .frame(width: 6, height: 6)
                            }
                        }
                        .frame(width: cell, height: cell)
                        .overlay(Rectangle().strokeBorder(p.ink.opacity(0.35), lineWidth: 1))
                        .contentShape(Rectangle())
                        .onTapGesture {
                            vm.toggleCell(idx)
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
