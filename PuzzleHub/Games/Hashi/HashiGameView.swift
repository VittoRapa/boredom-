import SwiftUI
import Combine

struct HashiIsland: Identifiable, Equatable {
    let id: Int
    let r: Int
    let c: Int
    let target: Int
}

struct HashiEdgeKey: Hashable {
    let a: Int
    let b: Int
    init(_ x: Int, _ y: Int) {
        self.a = min(x, y)
        self.b = max(x, y)
    }
}

struct HashiPuzzle {
    let size: Int
    let islands: [HashiIsland]
    let solutionBridges: [HashiEdgeKey: Int]

    static func generate(size: Int) -> HashiPuzzle {
        // Construct guaranteed planar connected tree of islands (no crossing bridges!)
        let targetIslands = size == 5 ? 7 : 9
        var coords: [(Int, Int)] = [(size / 2, size / 2)]
        var occupied = Set<Int>([(size / 2) * size + (size / 2)])
        var edgeCounts: [HashiEdgeKey: Int] = [:]
        var usedSegments: [(r1: Int, c1: Int, r2: Int, c2: Int)] = []

        func crosses(r1: Int, c1: Int, r2: Int, c2: Int) -> Bool {
            let h1 = r1 == r2
            for s in usedSegments {
                let h2 = s.r1 == s.r2
                if h1 == h2 { continue }
                let hr = h1 ? r1 : s.r1
                let hcMin = h1 ? min(c1, c2) : min(s.c1, s.c2)
                let hcMax = h1 ? max(c1, c2) : max(s.c1, s.c2)
                let vc = h1 ? s.c1 : c1
                let vrMin = h1 ? min(s.r1, s.r2) : min(r1, r2)
                let vrMax = h1 ? max(s.r1, s.r2) : max(r1, r2)
                if vc > hcMin && vc < hcMax && hr > vrMin && hr < vrMax {
                    return true
                }
            }
            return false
        }

        let dirs = [(-1, 0), (1, 0), (0, -1), (0, 1)]
        for _ in 0..<80 {
            if coords.count >= targetIslands { break }
            let baseIdx = Int.random(in: 0..<coords.count)
            let (br, bc) = coords[baseIdx]
            let (dr, dc) = dirs.randomElement() ?? (0, 1)
            let dist = Int.random(in: 1...max(2, size - 2))
            let nr = br + dr * dist
            let nc = bc + dc * dist
            guard nr >= 0 && nr < size && nc >= 0 && nc < size else { continue }
            guard !occupied.contains(nr * size + nc) else { continue }

            // Check no intermediate island or crossing bridge
            var clear = true
            if dist > 1 {
                for step in 1..<dist {
                    if occupied.contains((br + dr * step) * size + (bc + dc * step)) {
                        clear = false
                        break
                    }
                }
            }
            if !clear || crosses(r1: br, c1: bc, r2: nr, c2: nc) { continue }

            let newId = coords.count
            coords.append((nr, nc))
            occupied.insert(nr * size + nc)
            usedSegments.append((br, bc, nr, nc))
            edgeCounts[HashiEdgeKey(baseIdx, newId)] = Bool.random() ? 2 : 1
        }

        var totals = [Int](repeating: 0, count: coords.count)
        for (edge, cnt) in edgeCounts {
            totals[edge.a] += cnt
            totals[edge.b] += cnt
        }

        let islands = coords.enumerated().map { idx, rc in
            HashiIsland(id: idx, r: rc.0, c: rc.1, target: totals[idx])
        }
        return HashiPuzzle(size: size, islands: islands, solutionBridges: edgeCounts)
    }
}

final class HashiViewModel: ObservableObject {
    @Published var size: Int = 5
    @Published var puzzle: HashiPuzzle = HashiPuzzle.generate(size: 5)
    @Published var bridges: [HashiEdgeKey: Int] = [:]
    @Published var selectedIsland: Int? = nil
    @Published var won: Bool = false

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "HASHI // PONTI"
    @Published var statusTitle: String = "COLLEGA TUTTE LE ISOLE"
    @Published var statusSub: String = "Tocca un'isola poi un'altra in riga o colonna (0, 1 o 2 ponti)."

    var onWin: (() -> Void)?

    func setSize(_ n: Int) {
        size = n
        newGame()
    }

    func newGame() {
        puzzle = HashiPuzzle.generate(size: size)
        bridges = [:]
        selectedIsland = nil
        won = false
        statusKind = .neutral
        statusBadge = "HASHI // \(size)x\(size)"
        statusTitle = "COLLEGA TUTTE LE ISOLE"
        statusSub = "Ogni isola indica il numero totale di ponti. Tutti collegati in un solo gruppo."
    }

    func currentCount(for id: Int) -> Int {
        bridges.reduce(0) { acc, kv in
            (kv.key.a == id || kv.key.b == id) ? acc + kv.value : acc
        }
    }

    func tapIsland(_ id: Int) {
        guard !won else { return }
        guard let sel = selectedIsland else {
            selectedIsland = id
            Haptics.selection()
            return
        }
        if sel == id {
            selectedIsland = nil
            return
        }

        let a = puzzle.islands[sel]
        let b = puzzle.islands[id]
        if a.r != b.r && a.c != b.c {
            selectedIsland = id
            Haptics.selection()
            return
        }
        if hasBlockingIsland(between: a, and: b) {
            statusKind = .warning
            statusBadge = "BLOCCATO"
            statusTitle = "ISOLA IN MEZZO"
            statusSub = "I ponti possono collegare solo isole direttamente visibili."
            selectedIsland = id
            Haptics.error()
            return
        }
        let key = HashiEdgeKey(sel, id)
        let cur = bridges[key] ?? 0
        if cur == 0 && crossesExistingBridge(a, b) {
            statusKind = .warning
            statusBadge = "INCROCIO"
            statusTitle = "I PONTI NON POSSONO INCROCIARSI"
            statusSub = "Rimuovi il ponte perpendicolare prima di collegare."
            selectedIsland = nil
            Haptics.error()
            return
        }
        let next = (cur + 1) % 3
        if next == 0 {
            bridges.removeValue(forKey: key)
        } else {
            bridges[key] = next
        }
        selectedIsland = nil
        Haptics.light()
        checkWin()
    }

    func hint() {
        guard !won else { return }
        for (edge, needed) in puzzle.solutionBridges {
            if (bridges[edge] ?? 0) != needed {
                bridges[edge] = needed
                Haptics.selection()
                statusKind = .info
                statusBadge = "HINT"
                statusTitle = "PONTE AGGIORNATO (\(needed))"
                statusSub = "Aggiunto dalla struttura ad albero risolutiva."
                checkWin()
                return
            }
        }
    }

    private func hasBlockingIsland(between a: HashiIsland, and b: HashiIsland) -> Bool {
        for isl in puzzle.islands where isl.id != a.id && isl.id != b.id {
            if a.r == b.r && isl.r == a.r && isl.c > min(a.c, b.c) && isl.c < max(a.c, b.c) { return true }
            if a.c == b.c && isl.c == a.c && isl.r > min(a.r, b.r) && isl.r < max(a.r, b.r) { return true }
        }
        return false
    }

    private func crossesExistingBridge(_ a: HashiIsland, _ b: HashiIsland) -> Bool {
        let h1 = a.r == b.r
        for (edge, cnt) in bridges where cnt > 0 {
            let i1 = puzzle.islands[edge.a]
            let i2 = puzzle.islands[edge.b]
            let h2 = i1.r == i2.r
            if h1 == h2 { continue }
            let hr = h1 ? a.r : i1.r
            let hcMin = h1 ? min(a.c, b.c) : min(i1.c, i2.c)
            let hcMax = h1 ? max(a.c, b.c) : max(i1.c, i2.c)
            let vc = h1 ? i1.c : a.c
            let vrMin = h1 ? min(i1.r, i2.r) : min(a.r, b.r)
            let vrMax = h1 ? max(i1.r, i2.r) : max(a.r, b.r)
            if vc > hcMin && vc < hcMax && hr > vrMin && hr < vrMax {
                return true
            }
        }
        return false
    }

    private func checkWin() {
        let allExact = puzzle.islands.allSatisfy { currentCount(for: $0.id) == $0.target }
        guard allExact else { return }

        // BFS connectivity check
        var vis = Set<Int>([0])
        var q = [0]
        while let cur = q.popLast() {
            for (edge, cnt) in bridges where cnt > 0 {
                if edge.a == cur && !vis.contains(edge.b) { vis.insert(edge.b); q.append(edge.b) }
                if edge.b == cur && !vis.contains(edge.a) { vis.insert(edge.a); q.append(edge.a) }
            }
        }
        if vis.count == puzzle.islands.count {
            won = true
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "COLLEGATE!"
            statusTitle = "RETE DI PONTI COMPLETA"
            statusSub = "Tutte le isole soddisfatte e connesse."
        } else {
            statusKind = .warning
            statusBadge = "ISOLE SEPARATE"
            statusTitle = "CREA UN UNICO GRUPPO"
            statusSub = "I numeri tornano ma ci sono gruppi scollegati."
        }
    }
}

struct HashiGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = HashiViewModel()
    @State private var boardWidth: CGFloat = 330

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "HASHI / PONTI", trailingBadge: "\(vm.size)x\(vm.size)") {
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

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button("PULISCI") {
                            Haptics.light()
                            vm.bridges = [:]
                            vm.selectedIsland = nil
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .alt))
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
            vm.onWin = { stats.recordWin(for: .hashi) }
        }
    }

    private var boardView: some View {
        let p = theme.palette
        let n = vm.size
        let cell = max(44, floor(boardWidth / CGFloat(n)))
        let side = cell * CGFloat(n)

        return ZStack(alignment: .topLeading) {
            // Hairline grid
            Canvas { ctx, _ in
                var path = Path()
                for i in 0..<n {
                    let pos = CGFloat(i) * cell + cell * 0.5
                    path.move(to: CGPoint(x: pos, y: 0))
                    path.addLine(to: CGPoint(x: pos, y: side))
                    path.move(to: CGPoint(x: 0, y: pos))
                    path.addLine(to: CGPoint(x: side, y: pos))
                }
                ctx.stroke(path, with: .color(p.ink.opacity(0.08)), lineWidth: 1)

                // Draw bridges
                for (edge, cnt) in vm.bridges where cnt > 0 {
                    let a = vm.puzzle.islands[edge.a]
                    let b = vm.puzzle.islands[edge.b]
                    let x1 = CGFloat(a.c) * cell + cell * 0.5
                    let y1 = CGFloat(a.r) * cell + cell * 0.5
                    let x2 = CGFloat(b.c) * cell + cell * 0.5
                    let y2 = CGFloat(b.r) * cell + cell * 0.5
                    if cnt == 1 {
                        var bp = Path()
                        bp.move(to: CGPoint(x: x1, y: y1))
                        bp.addLine(to: CGPoint(x: x2, y: y2))
                        ctx.stroke(bp, with: .color(theme.accentColor), lineWidth: 3.5)
                    } else {
                        let horiz = a.r == b.r
                        let dx: CGFloat = horiz ? 0 : 4.5
                        let dy: CGFloat = horiz ? 4.5 : 0
                        for sign: CGFloat in [-1, 1] {
                            var bp = Path()
                            bp.move(to: CGPoint(x: x1 + dx * sign, y: y1 + dy * sign))
                            bp.addLine(to: CGPoint(x: x2 + dx * sign, y: y2 + dy * sign))
                            ctx.stroke(bp, with: .color(p.ink), lineWidth: 3)
                        }
                    }
                }
            }
            .frame(width: side, height: side)
            .allowsHitTesting(false)

            // Islands
            ForEach(vm.puzzle.islands) { isl in
                let cur = vm.currentCount(for: isl.id)
                let exact = cur == isl.target
                let over = cur > isl.target
                let sel = vm.selectedIsland == isl.id

                ZStack {
                    Circle()
                        .fill(sel ? theme.accentSoftColor : (exact ? p.successSoft : (over ? theme.accentColor.opacity(0.32) : p.surface)))
                        .frame(width: cell * 0.72, height: cell * 0.72)
                        .overlay(Circle().strokeBorder(sel ? theme.accentColor : (exact ? p.success : p.ink), lineWidth: sel ? 3 : 2))
                    Text("\(isl.target)")
                        .font(BrutalistFont.mono(cell * 0.34, weight: .black))
                        .foregroundColor(over ? theme.accentColor : p.ink)
                }
                .frame(width: cell, height: cell)
                .offset(x: CGFloat(isl.c) * cell, y: CGFloat(isl.r) * cell)
                .contentShape(Rectangle())
                .onTapGesture {
                    vm.tapIsland(isl.id)
                }
            }
        }
        .frame(width: side, height: side)
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(8)
        .brutalistBox(fill: p.paperAlt.opacity(0.45), border: p.ink, lineWidth: 2)
    }
}
