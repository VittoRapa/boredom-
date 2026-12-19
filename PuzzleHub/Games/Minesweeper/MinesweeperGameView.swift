import SwiftUI
import Combine

struct MinesweeperPreset: Equatable, Hashable {
    let label: String
    let rows: Int
    let cols: Int
    let mines: Int

    static let small = MinesweeperPreset(label: "7x7", rows: 7, cols: 7, mines: 8)
    static let medium = MinesweeperPreset(label: "9x9", rows: 9, cols: 9, mines: 12)
    static let large = MinesweeperPreset(label: "11x11", rows: 11, cols: 11, mines: 19)
    static let all: [MinesweeperPreset] = [.small, .medium, .large]
}

struct MineDeduction {
    let index: Int
    let isMine: Bool
    let reason: String
    let sourceIndices: [Int]
}

private struct MineConstraint: Equatable {
    let source: Int
    let cells: Set<Int>
    let mines: Int
}

enum MinesweeperSolver {
    static func neighbors(of index: Int, rows: Int, cols: Int) -> [Int] {
        let r = index / cols
        let c = index % cols
        var out: [Int] = []
        out.reserveCapacity(8)
        for dr in -1...1 {
            for dc in -1...1 {
                if dr == 0 && dc == 0 { continue }
                let nr = r + dr
                let nc = c + dc
                if nr >= 0 && nr < rows && nc >= 0 && nc < cols {
                    out.append(nr * cols + nc)
                }
            }
        }
        return out
    }

    static func computeCounts(mines: Set<Int>, rows: Int, cols: Int) -> [Int] {
        var counts = [Int](repeating: 0, count: rows * cols)
        for m in mines {
            counts[m] = -1
            for nb in neighbors(of: m, rows: rows, cols: cols) where !mines.contains(nb) {
                counts[nb] += 1
            }
        }
        return counts
    }

    static func findDeduction(
        rows: Int,
        cols: Int,
        revealed: Set<Int>,
        knownMines: Set<Int>,
        counts: [Int]
    ) -> MineDeduction? {
        var constraints: [MineConstraint] = []

        for idx in revealed {
            let val = counts[idx]
            guard val > 0 else { continue }
            var unknown = Set<Int>()
            var flagged = 0
            for nb in neighbors(of: idx, rows: rows, cols: cols) {
                if knownMines.contains(nb) {
                    flagged += 1
                } else if !revealed.contains(nb) {
                    unknown.insert(nb)
                }
            }
            if unknown.isEmpty { continue }
            let rem = val - flagged
            if rem == 0, let target = unknown.first {
                let r = idx / cols + 1
                let c = idx % cols + 1
                return MineDeduction(
                    index: target,
                    isMine: false,
                    reason: "La cella (\(r),\(c)) ha già tutte le sue \(val) mine individuate: le altre vicine sono sicure.",
                    sourceIndices: [idx]
                )
            }
            if rem == unknown.count, let target = unknown.first {
                let r = idx / cols + 1
                let c = idx % cols + 1
                return MineDeduction(
                    index: target,
                    isMine: true,
                    reason: "La cella (\(r),\(c)) richiede ancora \(rem) mine in \(unknown.count) caselle chiuse: sono tutte mine.",
                    sourceIndices: [idx]
                )
            }
            constraints.append(MineConstraint(source: idx, cells: unknown, mines: rem))
        }

        // Pairwise subset reduction
        let count = constraints.count
        for i in 0..<count {
            let a = constraints[i]
            for j in 0..<count where i != j {
                let b = constraints[j]
                if a.cells.count < b.cells.count && a.cells.isSubset(of: b.cells) {
                    let diff = b.cells.subtracting(a.cells)
                    let diffMines = b.mines - a.mines
                    guard let target = diff.first else { continue }
                    let ar = a.source / cols + 1
                    let ac = a.source % cols + 1
                    let br = b.source / cols + 1
                    let bc = b.source % cols + 1

                    if diffMines == 0 {
                        return MineDeduction(
                            index: target,
                            isMine: false,
                            reason: "Le mine mancanti di (\(br),\(bc)) stanno già nel gruppo vicino a (\(ar),\(ac)): la cella residua è sicura.",
                            sourceIndices: [a.source, b.source]
                        )
                    }
                    if diffMines == diff.count {
                        return MineDeduction(
                            index: target,
                            isMine: true,
                            reason: "Per differenza tra (\(br),\(bc)) e (\(ar),\(ac)), restano \(diffMines) mine in \(diff.count) celle chiuse: sono tutte mine.",
                            sourceIndices: [a.source, b.source]
                        )
                    }
                }
            }
        }

        return nil
    }

    static func floodReveal(from start: Int, rows: Int, cols: Int, counts: [Int], revealed: inout Set<Int>) {
        var stack: [Int] = [start]
        while let cur = stack.popLast() {
            if revealed.contains(cur) { continue }
            if counts[cur] == -1 { continue }
            revealed.insert(cur)
            if counts[cur] == 0 {
                for nb in neighbors(of: cur, rows: rows, cols: cols) where !revealed.contains(nb) {
                    stack.append(nb)
                }
            }
        }
    }

    static func isSolvableWithoutGuessing(rows: Int, cols: Int, mines: Set<Int>, counts: [Int], firstTap: Int) -> Bool {
        var revealed = Set<Int>()
        var knownMines = Set<Int>()
        floodReveal(from: firstTap, rows: rows, cols: cols, counts: counts, revealed: &revealed)

        let targetSafe = rows * cols - mines.count
        var guardSteps = 0
        while revealed.count < targetSafe && guardSteps < rows * cols * 4 {
            guardSteps += 1
            guard let ded = findDeduction(
                rows: rows,
                cols: cols,
                revealed: revealed,
                knownMines: knownMines,
                counts: counts
            ) else {
                return false
            }
            if ded.isMine {
                if !mines.contains(ded.index) { return false }
                knownMines.insert(ded.index)
            } else {
                if mines.contains(ded.index) { return false }
                floodReveal(from: ded.index, rows: rows, cols: cols, counts: counts, revealed: &revealed)
            }
        }
        return revealed.count == targetSafe
    }

    static func generateNoGuess(preset: MinesweeperPreset, firstTap: Int) -> (mines: Set<Int>, counts: [Int], verified: Bool) {
        let total = preset.rows * preset.cols
        let safeZone = Set([firstTap] + neighbors(of: firstTap, rows: preset.rows, cols: preset.cols))
        let candidates = (0..<total).filter { !safeZone.contains($0) }
        let mineCount = min(preset.mines, candidates.count)

        var lastMines = Set<Int>()
        var lastCounts = [Int](repeating: 0, count: total)

        for _ in 0..<320 {
            var pool = candidates
            pool.shuffle()
            let mines = Set(pool.prefix(mineCount))
            let counts = computeCounts(mines: mines, rows: preset.rows, cols: preset.cols)
            lastMines = mines
            lastCounts = counts
            if isSolvableWithoutGuessing(rows: preset.rows, cols: preset.cols, mines: mines, counts: counts, firstTap: firstTap) {
                return (mines, counts, true)
            }
        }
        return (lastMines, lastCounts, false)
    }
}

enum MinesweeperPhase {
    case ready
    case playing
    case generating
    case won
    case lost
}

final class MinesweeperViewModel: ObservableObject {
    @Published var preset: MinesweeperPreset = .medium
    @Published var phase: MinesweeperPhase = .ready
    @Published var mines: Set<Int> = []
    @Published var counts: [Int] = []
    @Published var revealed: Set<Int> = []
    @Published var flags: Set<Int> = []
    @Published var explodedIndex: Int? = nil
    @Published var flagMode: Bool = false
    @Published var verifiedNoGuess: Bool = true
    @Published var activeHint: MineDeduction? = nil

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "NO-GUESS // PRONTO"
    @Published var statusTitle: String = "TOCCA UNA CELLA PER INIZIARE"
    @Published var statusSub: String = "Il generatore crea una mappa risolvibile al 100% solo per deduzione logica."

    var onWin: (() -> Void)?

    init() {
        resetBoard()
    }

    var remainingMines: Int {
        max(0, preset.mines - flags.count)
    }

    var revealedCount: Int { revealed.count }
    var totalSafe: Int { preset.rows * preset.cols - preset.mines }

    func setPreset(_ next: MinesweeperPreset) {
        preset = next
        resetBoard()
    }

    func resetBoard() {
        phase = .ready
        mines = []
        counts = [Int](repeating: 0, count: preset.rows * preset.cols)
        revealed = []
        flags = []
        explodedIndex = nil
        activeHint = nil
        verifiedNoGuess = true
        statusKind = .neutral
        statusBadge = "NO-GUESS // \(preset.label)"
        statusTitle = "TOCCA UNA CELLA PER INIZIARE"
        statusSub = "\(preset.mines) mine. Primo tocco sicuro; nessun tiro casuale richiesto."
    }

    func tapCell(index: Int) {
        switch phase {
        case .generating, .won, .lost:
            return
        case .ready:
            if flagMode {
                toggleFlag(index: index)
                return
            }
            phase = .generating
            statusKind = .info
            statusBadge = "SOLVER // GENERAZIONE"
            statusTitle = "COSTRUZIONE MAPPA NO-GUESS..."
            statusSub = "Verifica deduzione completa senza indovinare."

            let chosenPreset = preset
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let gen = MinesweeperSolver.generateNoGuess(preset: chosenPreset, firstTap: index)
                DispatchQueue.main.async {
                    guard let self = self, self.phase == .generating else { return }
                    self.mines = gen.mines
                    self.counts = gen.counts
                    self.verifiedNoGuess = gen.verified
                    self.revealed = []
                    self.flags = []
                    MinesweeperSolver.floodReveal(
                        from: index,
                        rows: chosenPreset.rows,
                        cols: chosenPreset.cols,
                        counts: gen.counts,
                        revealed: &self.revealed
                    )
                    self.phase = .playing
                    Haptics.medium()
                    self.statusKind = gen.verified ? .success : .warning
                    self.statusBadge = gen.verified ? "NO-GUESS // GARANTITO" : "SOLVER // BEST EFFORT"
                    self.statusTitle = gen.verified ? "MAPPA 100% LOGICA PRONTA" : "MAPPA GENERATA"
                    self.statusSub = "Usa [HINT] per una deduzione spiegata o tieni premuto per mettere una bandiera."
                    self.checkWin()
                }
            }
        case .playing:
            activeHint = nil
            if revealed.contains(index) {
                chordReveal(index: index)
                return
            }
            if flagMode {
                toggleFlag(index: index)
                return
            }
            if flags.contains(index) {
                return
            }
            revealSingle(index: index)
        }
    }

    func toggleFlag(index: Int) {
        guard phase == .playing || phase == .ready else { return }
        guard !revealed.contains(index) else { return }
        activeHint = nil
        if flags.contains(index) {
            flags.remove(index)
        } else {
            flags.insert(index)
        }
        Haptics.selection()
    }

    private func revealSingle(index: Int) {
        if mines.contains(index) {
            explodedIndex = index
            phase = .lost
            Haptics.error()
            statusKind = .error
            statusBadge = "ESPLOSIONE"
            statusTitle = "MINA COLPITA"
            statusSub = "Premi NUOVA per generare una nuova mappa no-guess."
            return
        }
        MinesweeperSolver.floodReveal(
            from: index,
            rows: preset.rows,
            cols: preset.cols,
            counts: counts,
            revealed: &revealed
        )
        Haptics.light()
        checkWin()
    }

    private func chordReveal(index: Int) {
        let needed = counts[index]
        guard needed > 0 else { return }
        let nbs = MinesweeperSolver.neighbors(of: index, rows: preset.rows, cols: preset.cols)
        let flagCount = nbs.filter { flags.contains($0) }.count
        guard flagCount == needed else { return }
        var didReveal = false
        for nb in nbs where !revealed.contains(nb) && !flags.contains(nb) {
            didReveal = true
            revealSingle(index: nb)
            if phase == .lost || phase == .won { break }
        }
        if didReveal && phase == .playing {
            statusKind = .neutral
            statusBadge = "NO-GUESS // ATTIVO"
            statusTitle = "CELLE APERTE: \(revealed.count)/\(totalSafe)"
            statusSub = "Prosegui per deduzione o premi [HINT]."
        }
    }

    private func checkWin() {
        guard phase == .playing else { return }
        if revealed.count >= totalSafe {
            phase = .won
            for m in mines { flags.insert(m) }
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "VITTORIA // LOGICA"
            statusTitle = "CAMPO BONIFICATO"
            statusSub = "Tutte le \(totalSafe) celle sicure aperte senza esplosioni."
        }
    }

    func requestHint() {
        guard phase == .playing else { return }
        // Only pass mines that are actually flagged correctly when explaining to user
        let correctFlags = flags.intersection(mines)
        if let wrongFlag = flags.subtracting(mines).first {
            let r = wrongFlag / preset.cols + 1
            let c = wrongFlag % preset.cols + 1
            statusKind = .warning
            statusBadge = "HINT // ATTENZIONE"
            statusTitle = "BANDIERA ERRATA IN (\(r),\(c))"
            statusSub = "Controlla questa casella: non è una mina."
            activeHint = MineDeduction(index: wrongFlag, isMine: false, reason: "Bandiera errata.", sourceIndices: [])
            Haptics.error()
            return
        }

        if let ded = MinesweeperSolver.findDeduction(
            rows: preset.rows,
            cols: preset.cols,
            revealed: revealed,
            knownMines: correctFlags,
            counts: counts
        ) {
            activeHint = ded
            let r = ded.index / preset.cols + 1
            let c = ded.index % preset.cols + 1
            statusKind = .info
            statusBadge = ded.isMine ? "HINT // MINA CERTA" : "HINT // SICURA"
            statusTitle = ded.isMine ? "SEGNA MINA IN (\(r),\(c))" : "APRI CELLA (\(r),\(c))"
            statusSub = ded.reason
            Haptics.selection()
        } else {
            statusKind = .warning
            statusBadge = "HINT // STATO"
            statusTitle = "NESSUNA MOSSA SINGOLA TROVATA"
            statusSub = "Verifica bandiere mancanti o prova a osservare le differenze tra numeri vicini."
        }
    }
}

struct MinesweeperGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = MinesweeperViewModel()
    @State private var boardWidth: CGFloat = 335

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "CAMPO MINATO", trailingBadge: "NO-GUESS") {
                        dismiss()
                    }

                    HStack(spacing: 8) {
                        BrutalistSegmented(
                            options: MinesweeperPreset.all.map { ($0, "[\($0.label)]") },
                            selection: Binding(get: { vm.preset }, set: { vm.setPreset($0) }),
                            height: 44
                        )

                        Button("NUOVA") {
                            Haptics.light()
                            vm.resetBoard()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .accent))
                        .frame(width: 96)
                    }

                    BrutalistStatStrip(items: [
                        ("MINE", "\(vm.remainingMines)"),
                        ("APERTE", "\(vm.revealedCount)/\(vm.totalSafe)"),
                        ("LOGICA", vm.verifiedNoGuess ? "100%" : "AUTO")
                    ])

                    boardCard

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button(vm.flagMode ? "[MODALITA: BANDIERA]" : "[MODALITA: SCAVA]") {
                            Haptics.selection()
                            vm.flagMode.toggle()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: vm.flagMode ? .accent : .surface, fontSize: 11))

                        Button("HINT") {
                            vm.requestHint()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .ink))
                        .frame(width: 104)
                        .disabled(vm.phase != .playing)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .minesweeper) }
        }
    }

    private var boardCard: some View {
        let rows = vm.preset.rows
        let cols = vm.preset.cols
        let cell = max(24, floor(boardWidth / CGFloat(cols)))
        let totalW = cell * CGFloat(cols)

        return VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<cols, id: \.self) { c in
                        cellView(index: r * cols + c, size: cell)
                    }
                }
            }
        }
        .frame(width: totalW)
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(8)
        .brutalistBox(fill: BrutalistColor.surface, border: BrutalistColor.ink, lineWidth: 2)
    }

    @ViewBuilder
    private func cellView(index: Int, size: CGFloat) -> some View {
        let isRevealed = vm.revealed.contains(index)
        let isFlagged = vm.flags.contains(index)
        let isMine = vm.mines.contains(index)
        let isExploded = vm.explodedIndex == index
        let isHintTarget = vm.activeHint?.index == index
        let isHintSource = vm.activeHint?.sourceIndices.contains(index) ?? false
        let showMine = vm.phase == .lost && isMine

        let bg: Color = {
            if isExploded { return BrutalistColor.accent }
            if isHintTarget {
                return (vm.activeHint?.isMine ?? false) ? BrutalistColor.accentSoft : BrutalistColor.successSoft
            }
            if isHintSource { return BrutalistColor.infoBlueSoft }
            if isRevealed { return BrutalistColor.surface }
            return BrutalistColor.paperAlt
        }()

        ZStack {
            bg

            if showMine {
                Circle()
                    .fill(isExploded ? BrutalistColor.onAccent : BrutalistColor.ink)
                    .frame(width: size * 0.48, height: size * 0.48)
            } else if isFlagged && !isRevealed {
                Text("⚑")
                    .font(.system(size: size * 0.56, weight: .bold))
                    .foregroundColor(BrutalistColor.accent)
            } else if isRevealed {
                let n = vm.counts[index]
                if n > 0 {
                    Text("\(n)")
                        .font(BrutalistFont.mono(size * 0.5, weight: .black))
                        .foregroundColor(numberColor(n))
                }
            }
        }
        .frame(width: size, height: size)
        .overlay(Rectangle().strokeBorder(BrutalistColor.ink, lineWidth: isRevealed ? 0.75 : 1.5))
        .overlay {
            if isHintTarget {
                let c = (vm.activeHint?.isMine ?? false) ? BrutalistColor.accent : BrutalistColor.success
                Rectangle().strokeBorder(c, lineWidth: 3)
            } else if isHintSource {
                Rectangle().strokeBorder(BrutalistColor.infoBlue, lineWidth: 2)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            vm.tapCell(index: index)
        }
        .onLongPressGesture(minimumDuration: 0.35) {
            vm.toggleFlag(index: index)
        }
    }

    private func numberColor(_ n: Int) -> Color {
        let dark = theme.palette.isDark
        switch n {
        case 1: return BrutalistColor.infoBlue
        case 2: return BrutalistColor.success
        case 3: return BrutalistColor.accent
        case 4: return dark ? Color(red: 178 / 255, green: 142 / 255, blue: 255 / 255) : Color(red: 72 / 255, green: 35 / 255, blue: 122 / 255)
        case 5: return dark ? Color(red: 245 / 255, green: 148 / 255, blue: 112 / 255) : Color(red: 138 / 255, green: 43 / 255, blue: 22 / 255)
        case 6: return dark ? Color(red: 72 / 255, green: 214 / 255, blue: 214 / 255) : Color(red: 16 / 255, green: 108 / 255, blue: 112 / 255)
        default: return BrutalistColor.ink
        }
    }
}
