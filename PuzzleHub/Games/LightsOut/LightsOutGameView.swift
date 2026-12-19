import SwiftUI
import Combine

struct LightsOutSolution {
    let rank: Int
    let nullity: Int
    let optimalMask: UInt64
    let optimalMoves: Int
}

enum LightsOutGF2 {
    static func toggleMask(n: Int, index: Int) -> UInt64 {
        let r = index / n
        let c = index % n
        var mask: UInt64 = 1 << UInt64(index)
        if r > 0 { mask |= 1 << UInt64((r - 1) * n + c) }
        if r < n - 1 { mask |= 1 << UInt64((r + 1) * n + c) }
        if c > 0 { mask |= 1 << UInt64(r * n + (c - 1)) }
        if c < n - 1 { mask |= 1 << UInt64(r * n + (c + 1)) }
        return mask
    }

    static func apply(pressMask: UInt64, n: Int) -> UInt64 {
        let total = n * n
        var board: UInt64 = 0
        for i in 0..<total {
            if ((pressMask >> UInt64(i)) & 1) == 1 {
                board ^= toggleMask(n: n, index: i)
            }
        }
        return board
    }

    static func solve(board: UInt64, n: Int) -> LightsOutSolution? {
        let m = n * n
        var mat = [UInt64](repeating: 0, count: m)
        var rhs = [UInt8](repeating: 0, count: m)

        for i in 0..<m {
            mat[i] = toggleMask(n: n, index: i)
            rhs[i] = UInt8((board >> UInt64(i)) & 1)
        }

        var pivotColForRow = [Int](repeating: -1, count: m)
        var pivotRowForCol = [Int](repeating: -1, count: m)
        var rank = 0

        for col in 0..<m {
            var pivot = -1
            for r in rank..<m {
                if ((mat[r] >> UInt64(col)) & 1) == 1 {
                    pivot = r
                    break
                }
            }
            if pivot == -1 { continue }
            if pivot != rank {
                mat.swapAt(rank, pivot)
                rhs.swapAt(rank, pivot)
            }
            for r in 0..<m where r != rank {
                if ((mat[r] >> UInt64(col)) & 1) == 1 {
                    mat[r] ^= mat[rank]
                    rhs[r] ^= rhs[rank]
                }
            }
            pivotColForRow[rank] = col
            pivotRowForCol[col] = rank
            rank += 1
        }

        for r in rank..<m {
            if rhs[r] == 1 {
                return nil
            }
        }

        var particular: UInt64 = 0
        for r in 0..<rank {
            if rhs[r] == 1 {
                particular |= 1 << UInt64(pivotColForRow[r])
            }
        }

        var basis: [UInt64] = []
        for col in 0..<m where pivotRowForCol[col] == -1 {
            var v: UInt64 = 1 << UInt64(col)
            for r in 0..<rank {
                if ((mat[r] >> UInt64(col)) & 1) == 1 {
                    v |= 1 << UInt64(pivotColForRow[r])
                }
            }
            basis.append(v)
        }

        let k = min(basis.count, 16)
        var best = particular
        var bestCount = particular.nonzeroBitCount

        if k > 0 {
            let combos = 1 << k
            for s in 1..<combos {
                var candidate = particular
                for b in 0..<k {
                    if ((s >> b) & 1) == 1 {
                        candidate ^= basis[b]
                    }
                }
                let cnt = candidate.nonzeroBitCount
                if cnt < bestCount {
                    bestCount = cnt
                    best = candidate
                }
            }
        }

        return LightsOutSolution(
            rank: rank,
            nullity: basis.count,
            optimalMask: best,
            optimalMoves: bestCount
        )
    }

    static func generate(n: Int) -> (board: UInt64, solution: LightsOutSolution) {
        let m = n * n
        let targetPresses: ClosedRange<Int>
        switch n {
        case 3: targetPresses = 3...5
        case 4: targetPresses = 4...7
        default: targetPresses = 5...9
        }

        for _ in 0..<40 {
            var presses: UInt64 = 0
            let count = Int.random(in: targetPresses)
            var indices = Array(0..<m)
            indices.shuffle()
            for i in 0..<min(count, m) {
                presses |= 1 << UInt64(indices[i])
            }
            let board = apply(pressMask: presses, n: n)
            if board != 0, let sol = solve(board: board, n: n), sol.optimalMoves >= 2 {
                return (board, sol)
            }
        }

        // Guaranteed non-zero fallback
        let fallback = toggleMask(n: n, index: m / 2)
        let sol = solve(board: fallback, n: n) ?? LightsOutSolution(rank: m, nullity: 0, optimalMask: 1 << UInt64(m / 2), optimalMoves: 1)
        return (fallback, sol)
    }
}

final class LightsOutViewModel: ObservableObject {
    @Published var size: Int = 5
    @Published var initialBoard: UInt64 = 0
    @Published var board: UInt64 = 0
    @Published var moves: Int = 0
    @Published var history: [UInt64] = []
    @Published var solution: LightsOutSolution? = nil
    @Published var showSolution: Bool = false
    @Published var hintIndex: Int? = nil
    @Published var round: Int = 1
    @Published var won: Bool = false

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "GF(2) // ATTIVO"
    @Published var statusTitle: String = "SPEGNI TUTTE LE LUCI"
    @Published var statusSub: String = "Ogni tocco inverte la cella e le adiacenti ortogonali."

    var onWin: (() -> Void)?

    init() {
        newGame(incrementRound: false)
    }

    func setSize(_ n: Int) {
        size = n
        round = 1
        newGame(incrementRound: false)
    }

    func newGame(incrementRound: Bool) {
        if incrementRound { round += 1 }
        let gen = LightsOutGF2.generate(n: size)
        initialBoard = gen.board
        board = gen.board
        solution = gen.solution
        moves = 0
        history = []
        hintIndex = nil
        showSolution = false
        won = false
        statusKind = .neutral
        statusBadge = "GF(2) // \(size)x\(size)"
        statusTitle = "SPEGNI TUTTE LE LUCI"
        statusSub = "Soluzione ottima trovata su GF(2): \(gen.solution.optimalMoves) mosse (nullspace: \(gen.solution.nullity))."
    }

    func reset() {
        board = initialBoard
        moves = 0
        history = []
        hintIndex = nil
        won = false
        solution = LightsOutGF2.solve(board: board, n: size)
        statusKind = .neutral
        statusBadge = "GF(2) // RESET"
        statusTitle = "GRIGLIA RIPRISTINATA"
        if let sol = solution {
            statusSub = "Mosse minime da qui: \(sol.optimalMoves)."
        }
    }

    func undo() {
        guard let prev = history.popLast() else { return }
        board = prev
        moves = max(0, moves - 1)
        hintIndex = nil
        won = board == 0
        solution = LightsOutGF2.solve(board: board, n: size)
        Haptics.light()
    }

    func tap(index: Int) {
        guard !won else { return }
        history.append(board)
        board ^= LightsOutGF2.toggleMask(n: size, index: index)
        moves += 1
        hintIndex = nil
        solution = LightsOutGF2.solve(board: board, n: size)

        if board == 0 {
            won = true
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "GF(2) // RISOLTO"
            statusTitle = "TUTTE SPENTE IN \(moves) MOSSE"
            statusSub = "Ogni pressione si somma mod 2: l'ordine delle mosse non conta."
        } else {
            Haptics.light()
            statusKind = .neutral
            statusBadge = "GF(2) // ATTIVO"
            statusTitle = "SPEGNI LE LUCI RIMASTE: \(board.nonzeroBitCount)"
            if let sol = solution {
                statusSub = "Ottimo residuo: \(sol.optimalMoves) mosse."
            }
        }
    }

    func triggerHint() {
        guard !won else { return }
        let sol = LightsOutGF2.solve(board: board, n: size)
        solution = sol
        guard let mask = sol?.optimalMask, mask != 0 else { return }
        let idx = mask.trailingZeroBitCount
        hintIndex = idx
        let r = idx / size + 1
        let c = idx % size + 1
        Haptics.selection()
        statusKind = .info
        statusBadge = "HINT // GF(2)"
        statusTitle = "PREMI RIGA \(r), COLONNA \(c)"
        statusSub = "Mossa appartenente al vettore soluzione di peso minimo."
    }

    func toggleSolution() {
        Haptics.selection()
        solution = LightsOutGF2.solve(board: board, n: size)
        showSolution.toggle()
    }

    func isLit(_ index: Int) -> Bool {
        ((board >> UInt64(index)) & 1) == 1
    }

    func isInSolution(_ index: Int) -> Bool {
        guard let mask = solution?.optimalMask else { return false }
        return ((mask >> UInt64(index)) & 1) == 1
    }
}

struct LightsOutGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = LightsOutViewModel()
    @State private var boardWidth: CGFloat = 335

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "LIGHTS OUT", trailingBadge: "GF(2)") {
                        dismiss()
                    }

                    HStack(spacing: 8) {
                        BrutalistSegmented(
                            options: [(3, "[3x3]"), (4, "[4x4]"), (5, "[5x5]")],
                            selection: Binding(get: { vm.size }, set: { vm.setSize($0) }),
                            height: 44
                        )

                        Button("GENERA") {
                            Haptics.light()
                            vm.newGame(incrementRound: true)
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .accent))
                        .frame(width: 104)
                    }

                    BrutalistStatStrip(items: [
                        ("MOSSE", "\(vm.moves)"),
                        ("MIN", "\(vm.solution?.optimalMoves ?? 0)"),
                        ("DIM(KER)", "\(vm.solution?.nullity ?? 0)")
                    ])

                    boardCard

                    if let sol = vm.solution {
                        HStack(spacing: 8) {
                            Text("RANGO A: \(sol.rank)/\(vm.size * vm.size)")
                            Spacer()
                            Text("SOL. POSSIBILI: \(1 << min(sol.nullity, 16))")
                        }
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .foregroundColor(BrutalistColor.muted)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .brutalistBox(fill: BrutalistColor.paperAlt, border: BrutalistColor.ink, lineWidth: 1.5)
                    }

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button("ANNULLA") { vm.undo() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface))
                            .disabled(vm.history.isEmpty)

                        Button("RESET") {
                            Haptics.light()
                            vm.reset()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .alt))

                        Button("HINT") { vm.triggerHint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink))
                            .disabled(vm.won)
                    }

                    HStack(spacing: 8) {
                        Button(vm.showSolution ? "[NASCONDI VETTORI]" : "[MOSTRA SOLUZIONE GF(2)]") {
                            vm.toggleSolution()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: vm.showSolution ? .ink : .alt, minHeight: 40, fontSize: 11))

                        if vm.won {
                            Button("NUOVA") {
                                Haptics.light()
                                vm.newGame(incrementRound: true)
                            }
                            .buttonStyle(BrutalistButtonStyle(variant: .success, minHeight: 40, fontSize: 11))
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .lightsOut) }
        }
    }

    private var boardCard: some View {
        let n = vm.size
        let spacing: CGFloat = 5
        let cell = max(36, floor((boardWidth - spacing * CGFloat(n - 1)) / CGFloat(n)))

        return VStack(spacing: spacing) {
            ForEach(0..<n, id: \.self) { r in
                HStack(spacing: spacing) {
                    ForEach(0..<n, id: \.self) { c in
                        let idx = r * n + c
                        let lit = vm.isLit(idx)
                        let showDot = vm.showSolution && vm.isInSolution(idx)
                        let isHint = vm.hintIndex == idx

                        Button {
                            vm.tap(index: idx)
                        } label: {
                            ZStack {
                                Rectangle()
                                    .fill(lit ? BrutalistColor.accent : BrutalistColor.paperAlt)

                                if isHint {
                                    Rectangle()
                                        .strokeBorder(BrutalistColor.infoBlue, lineWidth: 4)
                                }

                                if showDot || isHint {
                                    Circle()
                                        .fill(lit ? BrutalistColor.onAccent : BrutalistColor.ink)
                                        .frame(width: cell * 0.28, height: cell * 0.28)
                                        .overlay(
                                            Circle().strokeBorder(
                                                isHint ? BrutalistColor.infoBlue : BrutalistColor.ink,
                                                lineWidth: 2
                                            )
                                        )
                                }
                            }
                            .frame(width: cell, height: cell)
                            .overlay(Rectangle().strokeBorder(BrutalistColor.ink, lineWidth: 2))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(10)
        .brutalistBox(fill: BrutalistColor.surface, border: BrutalistColor.ink, lineWidth: 2)
    }
}
