import SwiftUI
import Combine

enum ParitaMode: String, CaseIterable {
    case solo = "SOLO"
    case vs = "1VS1"
}

struct GridCoord: Equatable, Hashable {
    let r: Int
    let c: Int
}

enum ParitaSoloPhase {
    case playing
    case won
}

enum ParitaVSPhase {
    case g1Pick
    case g1Confirm
    case handoff
    case g2Guess
    case result
}

final class ParitaViewModel: ObservableObject {
    @Published var mode: ParitaMode = .solo
    @Published var baseSize: Int = 4
    @Published var grid: [[Int]] = []
    @Published var showCount: Bool = false
    @Published var round: Int = 1

    // SOLO
    @Published var soloPhase: ParitaSoloPhase = .playing
    @Published var soloTarget: GridCoord? = nil
    @Published var soloErrors: Int = 0
    @Published var soloWrongSet: Set<GridCoord> = []

    // 1VS1
    @Published var vsPhase: ParitaVSPhase = .g1Pick
    @Published var vsTarget: GridCoord? = nil
    @Published var vsG2Pick: GridCoord? = nil
    @Published var scoreG1: Int = 0
    @Published var scoreG2: Int = 0

    // Status
    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "SOLO // ATTIVO"
    @Published var statusTitle: String = "1 PALLINO INVERTITO. TROVALO."
    @Published var statusSub: String = "Tocca la cella in cui riga e colonna hanno un numero dispari di pallini neri."

    var onSoloWin: (() -> Void)?

    init() {
        startRound(incrementRound: false)
    }

    var totalSize: Int { grid.count }

    func colLetter(_ c: Int) -> String {
        guard totalSize > 0 else { return "" }
        if c == totalSize - 1 { return "P" }
        guard let scalar = UnicodeScalar(65 + c) else { return "?" }
        return String(Character(scalar))
    }

    func rowLabel(_ r: Int) -> String {
        guard totalSize > 0 else { return "" }
        return r == totalSize - 1 ? "P" : "\(r + 1)"
    }

    func coordName(_ coord: GridCoord) -> String {
        colLetter(coord.c) + rowLabel(coord.r)
    }

    func rowSum(_ r: Int) -> Int {
        guard r >= 0 && r < grid.count else { return 0 }
        return grid[r].reduce(0, +)
    }

    func colSum(_ c: Int) -> Int {
        var s = 0
        for row in grid where c < row.count {
            s += row[c]
        }
        return s
    }

    private func buildEvenGrid(n: Int) -> [[Int]] {
        var m: [[Int]] = []
        for _ in 0..<n {
            var row: [Int] = []
            var sum = 0
            for _ in 0..<n {
                let v = Bool.random() ? 1 : 0
                row.append(v)
                sum += v
            }
            row.append(sum % 2)
            m.append(row)
        }
        var lastRow: [Int] = []
        for c in 0...n {
            var sum = 0
            for r in 0..<n {
                sum += m[r][c]
            }
            lastRow.append(sum % 2)
        }
        m.append(lastRow)
        return m
    }

    private func setStatus(_ kind: StatusKind, badge: String, title: String, sub: String) {
        statusKind = kind
        statusBadge = badge
        statusTitle = title
        statusSub = sub
    }

    func switchMode(_ next: ParitaMode) {
        guard mode != next else { return }
        mode = next
        round = 1
        startRound(incrementRound: false)
    }

    func setSize(_ size: Int) {
        baseSize = size
        startRound(incrementRound: false)
    }

    func toggleCount() {
        Haptics.selection()
        showCount.toggle()
    }

    func startRound(incrementRound: Bool) {
        if mode == .solo {
            if incrementRound { round += 1 }
            var newGrid = buildEvenGrid(n: baseSize)
            let total = newGrid.count
            let tr = Int.random(in: 0..<total)
            let tc = Int.random(in: 0..<total)
            newGrid[tr][tc] = newGrid[tr][tc] == 1 ? 0 : 1
            grid = newGrid
            soloTarget = GridCoord(r: tr, c: tc)
            soloErrors = 0
            soloWrongSet = []
            soloPhase = .playing
            setStatus(
                .neutral,
                badge: "SOLO // ATTIVO",
                title: "1 PALLINO INVERTITO. TROVALO.",
                sub: "Tocca la cella in cui riga e colonna hanno un numero dispari di pallini neri."
            )
        } else {
            grid = buildEvenGrid(n: baseSize)
            vsTarget = nil
            vsG2Pick = nil
            vsPhase = .g1Pick
            setStatus(
                .neutral,
                badge: "1VS1 // FASE 1",
                title: "G1: TOCCA 1 PALLINO",
                sub: "La griglia ha parità pari su tutte le righe e colonne. Tocca una cella per invertirla."
            )
        }
    }

    func handleTap(r: Int, c: Int) {
        let coord = GridCoord(r: r, c: c)
        let name = coordName(coord)
        if mode == .solo {
            guard soloPhase == .playing, let target = soloTarget else { return }
            if coord == target {
                soloPhase = .won
                Haptics.success()
                onSoloWin?()
                setStatus(
                    .success,
                    badge: "SOLO // TROVATO",
                    title: "CORRETTO: \(name)",
                    sub: "Errori in questo round: \(soloErrors). Premi NUOVA per continuare."
                )
            } else {
                soloErrors += 1
                soloWrongSet.insert(coord)
                Haptics.error()
                setStatus(
                    .error,
                    badge: "SOLO // ERRORE",
                    title: "SBAGLIATO: \(name)",
                    sub: "Errori: \(soloErrors). Controlla riga e colonna con conteggio dispari."
                )
            }
        } else {
            switch vsPhase {
            case .g1Pick:
                grid[r][c] = grid[r][c] == 1 ? 0 : 1
                vsTarget = coord
                vsPhase = .g1Confirm
                Haptics.medium()
                setStatus(
                    .neutral,
                    badge: "1VS1 // CONFERMA",
                    title: "SELEZIONATA: \(name)",
                    sub: "Premi PASSA A G2 per nascondere la mossa o ANNULLA per cambiare cella."
                )
            case .g2Guess:
                guard let target = vsTarget else { return }
                vsG2Pick = coord
                let targetName = coordName(target)
                if coord == target {
                    scoreG2 += 1
                    Haptics.success()
                    setStatus(
                        .success,
                        badge: "1VS1 // ESITO",
                        title: "G2 INDOVINA: \(targetName)",
                        sub: "Punto a G2. Premi NUOVO ROUND per rigiocare."
                    )
                } else {
                    scoreG1 += 1
                    Haptics.error()
                    setStatus(
                        .error,
                        badge: "1VS1 // ESITO",
                        title: "G1 VINCE (G2: \(name))",
                        sub: "La cella cambiata era \(targetName), evidenziata in verde."
                    )
                }
                vsPhase = .result
            default:
                break
            }
        }
    }

    func undoG1() {
        guard mode == .vs, vsPhase == .g1Confirm, let target = vsTarget else { return }
        grid[target.r][target.c] = grid[target.r][target.c] == 1 ? 0 : 1
        vsTarget = nil
        vsPhase = .g1Pick
        Haptics.light()
        setStatus(
            .neutral,
            badge: "1VS1 // FASE 1",
            title: "G1: TOCCA 1 PALLINO",
            sub: "Selezione annullata. Scegli una nuova cella sulla scacchiera."
        )
    }

    func passToG2() {
        guard mode == .vs, vsPhase == .g1Confirm else { return }
        vsPhase = .handoff
        Haptics.light()
        setStatus(
            .neutral,
            badge: "1VS1 // PASSAGGIO",
            title: "PASSA IL TELEFONO A G2",
            sub: "La griglia è temporaneamente coperta per non rivelare la scelta."
        )
    }

    func startG2() {
        guard mode == .vs, vsPhase == .handoff else { return }
        vsPhase = .g2Guess
        Haptics.medium()
        setStatus(
            .neutral,
            badge: "1VS1 // FASE 3",
            title: "G2: TROVA IL PALLINO",
            sub: "Tocca la cella in cui la riga e la colonna risultano dispari."
        )
    }
}

struct ParitaGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = ParitaViewModel()

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "PARITA", trailingBadge: "MOD 2") {
                        dismiss()
                    }

                    modeSwitch
                    controlsBar
                    scoreStrip
                    boardCard

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    actionBar
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onSoloWin = { stats.recordWin(for: .parita) }
        }
    }

    private var modeSwitch: some View {
        BrutalistSegmented(
            options: [(ParitaMode.solo, "[SOLO]"), (ParitaMode.vs, "[1VS1]")],
            selection: Binding(
                get: { vm.mode },
                set: { vm.switchMode($0) }
            )
        )
    }

    private var controlsBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                BrutalistSegmented(
                    options: [(4, "[4x4]"), (6, "[6x6]"), (8, "[8x8]")],
                    selection: Binding(
                        get: { vm.baseSize },
                        set: { vm.setSize($0) }
                    ),
                    height: 44
                )

                Button("GENERA") {
                    Haptics.light()
                    vm.startRound(incrementRound: false)
                }
                .buttonStyle(BrutalistButtonStyle(variant: .accent))
                .frame(width: 104)
            }

            Button(vm.showCount ? "[CONTEGGIO: ON]" : "[CONTEGGIO: OFF]") {
                vm.toggleCount()
            }
            .buttonStyle(BrutalistButtonStyle(variant: vm.showCount ? .ink : .alt, minHeight: 40, fontSize: 11))
        }
    }

    private var scoreStrip: some View {
        Group {
            if vm.mode == .solo {
                BrutalistStatStrip(items: [
                    ("ERRORI", "\(vm.soloErrors)"),
                    ("ROUND", "\(vm.round)")
                ])
            } else {
                BrutalistStatStrip(items: [
                    ("G1", "\(vm.scoreG1)"),
                    ("G2", "\(vm.scoreG2)")
                ])
            }
        }
    }

    private var boardCard: some View {
        Group {
            if vm.mode == .vs && vm.vsPhase == .handoff {
                VStack(spacing: 14) {
                    Text("1VS1 // FASE 2")
                        .font(BrutalistFont.mono(11, weight: .bold))
                        .tracking(1.1)
                        .foregroundColor(BrutalistColor.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .overlay(Rectangle().strokeBorder(BrutalistColor.accent, lineWidth: 1.5))

                    Text("PASSA IL TELEFONO")
                        .font(BrutalistFont.display(24, weight: .black))
                        .foregroundColor(theme.onInkColor)
                        .multilineTextAlignment(.center)

                    Text("La mossa di G1 è nascosta. Quando sei pronto, premi il pulsante qui sotto.")
                        .font(BrutalistFont.mono(12, weight: .regular))
                        .foregroundColor(theme.onInkColor.opacity(0.78))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)

                    Button("SONO G2 - INIZIA") {
                        vm.startG2()
                    }
                    .buttonStyle(BrutalistButtonStyle(variant: .accent, minHeight: 48, fontSize: 13))
                    .overlay(Rectangle().strokeBorder(theme.onInkColor, lineWidth: 2))
                    .frame(maxWidth: 260)
                }
                .frame(maxWidth: .infinity, minHeight: 280)
                .padding(20)
                .brutalistSolidBox(fill: BrutalistColor.ink, border: BrutalistColor.ink, lineWidth: 2)
            } else {
                ParitaBoardView(vm: vm)
                    .padding(8)
                    .brutalistBox(fill: BrutalistColor.surface, border: BrutalistColor.ink, lineWidth: 2)
            }
        }
    }

    @ViewBuilder
    private var actionBar: some View {
        if vm.mode == .solo {
            Button("NUOVA") {
                Haptics.light()
                vm.startRound(incrementRound: true)
            }
            .buttonStyle(BrutalistButtonStyle(variant: .ink))
        } else if vm.vsPhase == .g1Pick || vm.vsPhase == .g1Confirm {
            HStack(spacing: 8) {
                Button("ANNULLA") {
                    vm.undoG1()
                }
                .buttonStyle(BrutalistButtonStyle(variant: .surface))
                .disabled(vm.vsPhase != .g1Confirm)

                Button("PASSA A G2") {
                    vm.passToG2()
                }
                .buttonStyle(BrutalistButtonStyle(variant: .accent))
                .disabled(vm.vsPhase != .g1Confirm)
            }
        } else if vm.vsPhase == .result {
            Button("NUOVO ROUND") {
                Haptics.light()
                vm.startRound(incrementRound: false)
            }
            .buttonStyle(BrutalistButtonStyle(variant: .ink))
        }
    }
}

private struct ParitaBoardView: View {
    @ObservedObject var vm: ParitaViewModel
    @State private var measuredWidth: CGFloat = 335

    var body: some View {
        let total = vm.totalSize
        let coordSize: CGFloat = 20
        let countSize: CGFloat = vm.showCount ? 24 : 0
        let avail = max(120, measuredWidth - coordSize - countSize)
        let cellSize = floor(avail / CGFloat(max(1, total)))
        let boardWidth = coordSize + cellSize * CGFloat(total) + countSize

        VStack(spacing: 0) {
            // Header row
            HStack(spacing: 0) {
                Color.clear.frame(width: coordSize, height: coordSize)
                ForEach(0..<total, id: \.self) { c in
                    let isP = c == total - 1
                    Text(vm.colLetter(c))
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .foregroundColor(isP ? BrutalistColor.ink : BrutalistColor.muted)
                        .frame(width: cellSize, height: coordSize)
                        .background(isP ? BrutalistColor.paperAlt : Color.clear)
                }
                if vm.showCount {
                    Text("N")
                        .font(BrutalistFont.mono(9, weight: .bold))
                        .foregroundColor(BrutalistColor.muted)
                        .frame(width: countSize, height: coordSize)
                }
            }

            // Grid rows
            ForEach(0..<total, id: \.self) { r in
                let isPRow = r == total - 1
                HStack(spacing: 0) {
                    Text(vm.rowLabel(r))
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .foregroundColor(isPRow ? BrutalistColor.ink : BrutalistColor.muted)
                        .frame(width: coordSize, height: cellSize)
                        .background(isPRow ? BrutalistColor.paperAlt : Color.clear)

                    ForEach(0..<total, id: \.self) { c in
                        let isPCol = c == total - 1
                        cellView(r: r, c: c, isPRow: isPRow, isPCol: isPCol, size: cellSize)
                    }

                    if vm.showCount {
                        let s = vm.rowSum(r)
                        let even = s % 2 == 0
                        Text("\(s)")
                            .font(BrutalistFont.mono(9, weight: .bold))
                            .monospacedDigit()
                            .foregroundColor(even ? BrutalistColor.ink : BrutalistColor.onAccent)
                            .frame(width: countSize, height: cellSize)
                            .background(even ? BrutalistColor.paperAlt : BrutalistColor.accent)
                            .overlay(Rectangle().strokeBorder(BrutalistColor.ink, lineWidth: 1))
                    }
                }
            }

            // Bottom count row
            if vm.showCount {
                HStack(spacing: 0) {
                    Text("N")
                        .font(BrutalistFont.mono(9, weight: .bold))
                        .foregroundColor(BrutalistColor.muted)
                        .frame(width: coordSize, height: 22)
                    ForEach(0..<total, id: \.self) { c in
                        let s = vm.colSum(c)
                        let even = s % 2 == 0
                        Text("\(s)")
                            .font(BrutalistFont.mono(9, weight: .bold))
                            .monospacedDigit()
                            .foregroundColor(even ? BrutalistColor.ink : BrutalistColor.onAccent)
                            .frame(width: cellSize, height: 22)
                            .background(even ? BrutalistColor.paperAlt : BrutalistColor.accent)
                            .overlay(Rectangle().strokeBorder(BrutalistColor.ink, lineWidth: 1))
                    }
                    Text("M2")
                        .font(BrutalistFont.mono(8, weight: .bold))
                        .foregroundColor(BrutalistColor.muted)
                        .frame(width: countSize, height: 22)
                }
            }
        }
        .frame(width: boardWidth)
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - measuredWidth) > 0.5 {
                measuredWidth = w
            }
        }
    }

    @ViewBuilder
    private func cellView(r: Int, c: Int, isPRow: Bool, isPCol: Bool, size: CGFloat) -> some View {
        let coord = GridCoord(r: r, c: c)
        let value = vm.grid[r][c]
        let stateInfo = cellHighlight(coord)

        Button {
            vm.handleTap(r: r, c: c)
        } label: {
            ZStack {
                stateInfo.background
                Circle()
                    .fill(value == 1 ? BrutalistColor.ink : BrutalistColor.surface)
                    .overlay(Circle().strokeBorder(BrutalistColor.ink, lineWidth: 2))
                    .frame(width: size * 0.62, height: size * 0.62)
            }
            .frame(width: size, height: size)
            .overlay(Rectangle().strokeBorder(BrutalistColor.ink, lineWidth: 1))
            .overlay(alignment: .top) {
                if isPRow {
                    Rectangle().fill(BrutalistColor.ink).frame(height: 3)
                }
            }
            .overlay(alignment: .leading) {
                if isPCol {
                    Rectangle().fill(BrutalistColor.ink).frame(width: 3)
                }
            }
            .overlay {
                if let outline = stateInfo.outline {
                    Rectangle().strokeBorder(outline, lineWidth: 3)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(stateInfo.disabled)
    }

    private func cellHighlight(_ coord: GridCoord) -> (background: Color, outline: Color?, disabled: Bool) {
        let isParity = coord.r == vm.totalSize - 1 || coord.c == vm.totalSize - 1
        let baseBg = isParity ? BrutalistColor.paperAlt : BrutalistColor.surface

        if vm.mode == .solo {
            if vm.soloPhase == .won && vm.soloTarget == coord {
                return (BrutalistColor.successSoft, BrutalistColor.success, true)
            }
            if vm.soloWrongSet.contains(coord) {
                return (BrutalistColor.accentSoft, BrutalistColor.accent, vm.soloPhase != .playing)
            }
            return (baseBg, nil, vm.soloPhase != .playing)
        } else {
            let isTarget = vm.vsTarget == coord
            let isPick = vm.vsG2Pick == coord
            if vm.vsPhase == .g1Confirm && isTarget {
                return (BrutalistColor.accentSoft, BrutalistColor.accent, true)
            }
            if vm.vsPhase == .result {
                if isTarget {
                    return (BrutalistColor.successSoft, BrutalistColor.success, true)
                }
                if isPick {
                    return (BrutalistColor.accentSoft, BrutalistColor.accent, true)
                }
            }
            let disabled = vm.vsPhase == .g1Confirm || vm.vsPhase == .result
            return (baseBg, nil, disabled)
        }
    }
}
