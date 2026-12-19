import SwiftUI
import Combine

struct FlowLevel: Identifiable {
    let id = UUID()
    let title: String
    let size: Int
    let solution: [[Int]]

    var pairCount: Int { solution.count }

    // Verified 100% full-board covers (sum of lengths == size*size)
    static let campaign: [FlowLevel] = [
        FlowLevel(title: "5x5 A", size: 5, solution: [[4,9,14,19,24,23,22],[21,20,15,10,5,0,1],[18,17,16,11,6,7,2],[3,8,13,12]]),
        FlowLevel(title: "5x5 B", size: 5, solution: [[24,23,22,21,20,15],[10,5,0,1,2],[16,17,18,19,14,9],[4,3,8,13,12],[11,6,7]]),
        FlowLevel(title: "5x5 C", size: 5, solution: [[20,21,22,23,24,19,14],[0,5,10,15,16,17,18],[13,12,11,6,1,2,3],[4,9,8,7]]),
        FlowLevel(title: "6x6 A", size: 6, solution: [[35,34,33,32,31,30,24,18],[5,4,3,2,1,0,6,12],[11,10,9,8,7,13,19,25],[29,28,27,26,20,14,15,16],[21,22,23,17]]),
        FlowLevel(title: "6x6 B", size: 6, solution: [[5,4,3,2,1,0],[30,24,18,12,6,7,8],[11,10,9,15,14,13,19],[20,21,22,16,17],[23,29,35,34,33,32],[31,25,26,27,28]]),
        FlowLevel(title: "6x6 C", size: 6, solution: [[30,24,18,12,6,0,1],[31,32,33,34,35,29],[23,17,11,5,4,3,2],[10,9,8,7,13],[14,15,16,22,28,27,26],[21,20,19,25]]),
        FlowLevel(title: "7x7 A", size: 7, solution: [[48,47,46,45,44,43,42,35,28],[0,1,2,3,4,5,6,13],[36,29,22,21,14,7,8,9,10],[15,16,23,30,37,38,39,40,41],[20,27,34,33,32,31,24,17,18],[25,26,19,12,11]]),
        FlowLevel(title: "7x7 B", size: 7, solution: [[0,1,2,3,4,5,6,13],[42,43,44,45,46,47,48,41],[34,27,20,19,12,11,10,9],[26,33,40,39,38,37,36,35],[28,29,30,31,32,25,18,17],[24,23,16,15,8,7],[14,21,22]])
    ]
}

final class FlowFreeViewModel: ObservableObject {
    @Published var levelIndex: Int = 0
    @Published var level: FlowLevel = FlowLevel.campaign[0]
    @Published var paths: [[Int]] = []
    @Published var activeColor: Int? = nil
    @Published var won: Bool = false

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "FLOW // 5x5 A"
    @Published var statusTitle: String = "COLLEGA TUTTE LE COPPIE"
    @Published var statusSub: String = "Copri il 100% della griglia senza incrociare i percorsi."

    var onWin: (() -> Void)?

    init() {
        load(index: 0)
    }

    func load(index: Int) {
        let clamped = max(0, min(FlowLevel.campaign.count - 1, index))
        levelIndex = clamped
        level = FlowLevel.campaign[clamped]
        reset()
    }

    func reset() {
        paths = Array(repeating: [], count: level.pairCount)
        activeColor = nil
        won = false
        statusKind = .neutral
        statusBadge = "FLOW // \(level.title)"
        statusTitle = "COLLEGA TUTTE LE COPPIE"
        statusSub = "Trascina da un punto colorato al suo gemello. Riempi tutte le celle."
    }

    func endpointColor(at cell: Int) -> Int? {
        for (pid, sol) in level.solution.enumerated() {
            if sol.first == cell || sol.last == cell {
                return pid
            }
        }
        return nil
    }

    func isComplete(color: Int) -> Bool {
        let sol = level.solution[color]
        let p = paths[color]
        guard let first = p.first, let last = p.last, let sA = sol.first, let sB = sol.last else { return false }
        return p.count >= 2 && ((first == sA && last == sB) || (first == sB && last == sA))
    }

    var completedCount: Int {
        (0..<level.pairCount).filter { isComplete(color: $0) }.count
    }

    var filledCellCount: Int {
        var used = Set<Int>()
        for (pid, sol) in level.solution.enumerated() {
            if let a = sol.first { used.insert(a) }
            if let b = sol.last { used.insert(b) }
            for c in paths[pid] { used.insert(c) }
        }
        return used.count
    }

    func dragStart(at cell: Int) {
        guard !won else { return }
        if let pid = endpointColor(at: cell) {
            activeColor = pid
            paths[pid] = [cell]
            Haptics.selection()
            return
        }
        // Resume dragging from existing path body
        for pid in 0..<paths.count {
            if let idx = paths[pid].firstIndex(of: cell) {
                activeColor = pid
                paths[pid] = Array(paths[pid].prefix(idx + 1))
                Haptics.selection()
                return
            }
        }
    }

    func dragEnter(cell: Int) {
        guard !won, let pid = activeColor else { return }
        let current = paths[pid]
        guard let last = current.last, last != cell else { return }

        // Backtrack onto own path
        if let existingIdx = current.firstIndex(of: cell) {
            paths[pid] = Array(current.prefix(existingIdx + 1))
            return
        }

        // Prevent extending past already completed endpoint
        if isComplete(color: pid) { return }

        // Must be orthogonal neighbor
        let n = level.size
        let dr = abs(last / n - cell / n)
        let dc = abs(last % n - cell % n)
        guard dr + dc == 1 else { return }

        // Block stepping onto another color's endpoint
        if let ep = endpointColor(at: cell), ep != pid {
            return
        }

        // Cut any other color path occupying this cell
        for other in 0..<paths.count where other != pid {
            if let cutIdx = paths[other].firstIndex(of: cell) {
                paths[other] = Array(paths[other].prefix(cutIdx))
            }
        }

        paths[pid].append(cell)
        if isComplete(color: pid) {
            Haptics.medium()
            activeColor = nil
        }
        checkWin()
    }

    func dragEnd() {
        activeColor = nil
        checkWin()
    }

    func hint() {
        guard !won else { return }
        for pid in 0..<level.pairCount where !isComplete(color: pid) {
            let sol = level.solution[pid]
            let solSet = Set(sol)
            for other in 0..<paths.count where other != pid {
                if paths[other].contains(where: { solSet.contains($0) }) {
                    paths[other] = []
                }
            }
            paths[pid] = sol
            Haptics.selection()
            statusKind = .info
            statusBadge = "HINT"
            statusTitle = "COPPIA \(pid + 1) COLLEGATA"
            statusSub = "Percorso corretto mostrato dalla soluzione."
            checkWin()
            return
        }
    }

    private func checkWin() {
        if completedCount == level.pairCount && filledCellCount == level.size * level.size {
            won = true
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "RISOLTO // \(level.title)"
            statusTitle = "FLUSSO 100% COMPLETO!"
            statusSub = "Tutte le coppie collegate e nessuna cella vuota."
        }
    }

    static func pairColor(_ idx: Int) -> Color {
        let palette: [Color] = [
            Color(red: 209 / 255, green: 49 / 255, blue: 21 / 255),
            Color(red: 24 / 255, green: 102 / 255, blue: 214 / 255),
            Color(red: 30 / 255, green: 142 / 255, blue: 82 / 255),
            Color(red: 214 / 255, green: 142 / 255, blue: 12 / 255),
            Color(red: 138 / 255, green: 62 / 255, blue: 204 / 255),
            Color(red: 14 / 255, green: 148 / 255, blue: 164 / 255),
            Color(red: 204 / 255, green: 42 / 255, blue: 122 / 255)
        ]
        return palette[idx % palette.count]
    }
}

struct FlowFreeGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = FlowFreeViewModel()
    @State private var boardWidth: CGFloat = 328

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "FLOW FREE", trailingBadge: vm.level.title) {
                        dismiss()
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(FlowLevel.campaign.enumerated()), id: \.offset) { idx, lvl in
                                let active = vm.levelIndex == idx
                                Button {
                                    Haptics.selection()
                                    vm.load(index: idx)
                                } label: {
                                    Text(lvl.title)
                                        .font(BrutalistFont.mono(10, weight: .bold))
                                        .foregroundColor(active ? theme.onInkColor : theme.palette.ink)
                                        .padding(.horizontal, 9)
                                        .frame(minHeight: 36)
                                        .background(active ? theme.palette.ink : theme.palette.surface)
                                        .overlay(Rectangle().strokeBorder(theme.palette.ink, lineWidth: 1.5))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    BrutalistStatStrip(items: [
                        ("COPPIE", "\(vm.completedCount)/\(vm.level.pairCount)"),
                        ("PIENE", "\(vm.filledCellCount)/\(vm.level.size * vm.level.size)")
                    ])

                    boardView

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button("RESET") {
                            Haptics.light()
                            vm.reset()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .alt))

                        Button("HINT") { vm.hint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink))
                            .disabled(vm.won)

                        if vm.won {
                            Button("PROSSIMO →") {
                                vm.load(index: (vm.levelIndex + 1) % FlowLevel.campaign.count)
                            }
                            .buttonStyle(BrutalistButtonStyle(variant: .success))
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .flowFree) }
        }
    }

    private var boardView: some View {
        let p = theme.palette
        let n = vm.level.size
        let cell = max(36, floor(boardWidth / CGFloat(n)))
        let side = cell * CGFloat(n)

        return ZStack(alignment: .topLeading) {
            // Grid background
            VStack(spacing: 0) {
                ForEach(0..<n, id: \.self) { _ in
                    HStack(spacing: 0) {
                        ForEach(0..<n, id: \.self) { _ in
                            Rectangle()
                                .fill(p.paperAlt.opacity(0.65))
                                .frame(width: cell, height: cell)
                                .overlay(Rectangle().strokeBorder(p.ink.opacity(0.25), lineWidth: 1))
                        }
                    }
                }
            }

            // Drawn paths via Canvas
            Canvas { ctx, _ in
                for pid in 0..<vm.paths.count {
                    let pts = vm.paths[pid]
                    guard pts.count >= 2 else { continue }
                    var path = Path()
                    for (i, idx) in pts.enumerated() {
                        let x = CGFloat(idx % n) * cell + cell * 0.5
                        let y = CGFloat(idx / n) * cell + cell * 0.5
                        if i == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                    ctx.stroke(
                        path,
                        with: .color(FlowFreeViewModel.pairColor(pid)),
                        style: StrokeStyle(lineWidth: cell * 0.36, lineCap: .square, lineJoin: .miter)
                    )
                }
            }
            .frame(width: side, height: side)
            .allowsHitTesting(false)

            // Endpoints (numbered for accessibility & colorblind clarity)
            ForEach(0..<vm.level.pairCount, id: \.self) { pid in
                let sol = vm.level.solution[pid]
                if let first = sol.first, let last = sol.last {
                    ForEach([first, last], id: \.self) { cellIdx in
                        let x = CGFloat(cellIdx % n) * cell
                        let y = CGFloat(cellIdx / n) * cell
                        ZStack {
                            Circle()
                                .fill(FlowFreeViewModel.pairColor(pid))
                                .frame(width: cell * 0.64, height: cell * 0.64)
                                .overlay(Circle().strokeBorder(p.ink, lineWidth: 2))
                            Text("\(pid + 1)")
                                .font(BrutalistFont.mono(cell * 0.28, weight: .black))
                                .foregroundColor(.white)
                        }
                        .frame(width: cell, height: cell)
                        .offset(x: x, y: y)
                        .allowsHitTesting(false)
                    }
                }
            }
        }
        .frame(width: side, height: side)
        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2.5))
        .contentShape(Rectangle())
        .highPriorityGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let col = Int(value.location.x / cell)
                    let row = Int(value.location.y / cell)
                    guard row >= 0 && row < n && col >= 0 && col < n else { return }
                    let idx = row * n + col
                    if vm.activeColor == nil {
                        vm.dragStart(at: idx)
                    } else {
                        vm.dragEnter(cell: idx)
                    }
                }
                .onEnded { _ in
                    vm.dragEnd()
                }
        )
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(8)
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
    }
}
