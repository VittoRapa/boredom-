import SwiftUI
import Combine

struct RushCar: Equatable {
    var row: Int
    var col: Int
    let length: Int
    let isHorizontal: Bool

    var pos: Int {
        get { isHorizontal ? col : row }
        set {
            if isHorizontal {
                col = newValue
            } else {
                row = newValue
            }
        }
    }
}

struct RushLevel: Identifiable {
    let id = UUID()
    let title: String
    let optimalMoves: Int
    let cars: [RushCar]

    var difficulty: String {
        switch optimalMoves {
        case ...6: return "FACILE"
        case 7...11: return "MEDIO"
        case 12...17: return "DIFFICILE"
        default: return "ESPERTO"
        }
    }
}

struct RushMove {
    let carIndex: Int
    let newPos: Int
}

struct RushSolveResult {
    let moves: Int
    let statesExplored: Int
    let firstMove: RushMove?
}

enum RushHourSolver {
    static let gridSize = 6

    static func occupancy(for cars: [RushCar]) -> [Int] {
        var occ = [Int](repeating: -1, count: gridSize * gridSize)
        for (idx, car) in cars.enumerated() {
            for k in 0..<car.length {
                let r = car.isHorizontal ? car.row : car.row + k
                let c = car.isHorizontal ? car.col + k : car.col
                if r >= 0 && r < gridSize && c >= 0 && c < gridSize {
                    occ[r * gridSize + c] = idx
                }
            }
        }
        return occ
    }

    static func validRange(for carIndex: Int, in cars: [RushCar]) -> ClosedRange<Int> {
        let car = cars[carIndex]
        let occ = occupancy(for: cars)
        var minPos = car.pos
        while minPos > 0 {
            let check = minPos - 1
            let r = car.isHorizontal ? car.row : check
            let c = car.isHorizontal ? check : car.col
            if occ[r * gridSize + c] == -1 {
                minPos -= 1
            } else {
                break
            }
        }
        var maxPos = car.pos
        while maxPos + car.length < gridSize {
            let check = maxPos + car.length
            let r = car.isHorizontal ? car.row : check
            let c = car.isHorizontal ? check : car.col
            if occ[r * gridSize + c] == -1 {
                maxPos += 1
            } else {
                break
            }
        }
        return minPos...maxPos
    }

    static func solve(cars: [RushCar], maxStates: Int = 35000) -> RushSolveResult? {
        guard !cars.isEmpty else { return nil }
        let start = cars.map { UInt8($0.pos) }
        if start[0] == 4 {
            return RushSolveResult(moves: 0, statesExplored: 1, firstMove: nil)
        }

        let n = cars.count
        var queue: [[UInt8]] = [start]
        queue.reserveCapacity(1024)
        var parent: [Int] = [-1]
        parent.reserveCapacity(1024)
        var moveFromParent: [RushMove?] = [nil]
        moveFromParent.reserveCapacity(1024)
        var visited: Set<[UInt8]> = [start]
        visited.reserveCapacity(1024)

        var occ = [Int](repeating: -1, count: 36)
        var head = 0

        while head < queue.count && visited.count < maxStates {
            let s = queue[head]
            for i in 0..<36 { occ[i] = -1 }

            for i in 0..<n {
                let car = cars[i]
                let r0 = car.isHorizontal ? car.row : Int(s[i])
                let c0 = car.isHorizontal ? Int(s[i]) : car.col
                for k in 0..<car.length {
                    let rr = car.isHorizontal ? r0 : r0 + k
                    let cc = car.isHorizontal ? c0 + k : c0
                    occ[rr * 6 + cc] = i
                }
            }

            for i in 0..<n {
                let car = cars[i]
                let curPos = Int(s[i])
                let fixed = car.isHorizontal ? car.row : car.col

                // Slide negative
                var np = curPos - 1
                while np >= 0 {
                    let rr = car.isHorizontal ? fixed : np
                    let cc = car.isHorizontal ? np : fixed
                    if occ[rr * 6 + cc] != -1 { break }
                    var ns = s
                    ns[i] = UInt8(np)
                    if visited.insert(ns).inserted {
                        let newIdx = queue.count
                        queue.append(ns)
                        parent.append(head)
                        moveFromParent.append(RushMove(carIndex: i, newPos: np))
                        if i == 0 && np == 4 {
                            return buildResult(endIdx: newIdx, parent: parent, movesArr: moveFromParent, states: visited.count)
                        }
                    }
                    np -= 1
                }

                // Slide positive
                np = curPos + 1
                while np + car.length <= 6 {
                    let check = np + car.length - 1
                    let rr = car.isHorizontal ? fixed : check
                    let cc = car.isHorizontal ? check : fixed
                    if occ[rr * 6 + cc] != -1 { break }
                    var ns = s
                    ns[i] = UInt8(np)
                    if visited.insert(ns).inserted {
                        let newIdx = queue.count
                        queue.append(ns)
                        parent.append(head)
                        moveFromParent.append(RushMove(carIndex: i, newPos: np))
                        if i == 0 && np == 4 {
                            return buildResult(endIdx: newIdx, parent: parent, movesArr: moveFromParent, states: visited.count)
                        }
                    }
                    np += 1
                }
            }

            head += 1
        }
        return nil
    }

    private static func buildResult(endIdx: Int, parent: [Int], movesArr: [RushMove?], states: Int) -> RushSolveResult {
        var steps = 0
        var cur = endIdx
        var first: RushMove? = nil
        while parent[cur] != -1 {
            first = movesArr[cur]
            cur = parent[cur]
            steps += 1
        }
        return RushSolveResult(moves: steps, statesExplored: states, firstMove: first)
    }

    static func generate(minMoves: Int = 7, maxMoves: Int = 18) -> RushLevel? {
        for _ in 0..<260 {
            var occ = [Int](repeating: -1, count: 36)
            let redCol = Int.random(in: 0...2)
            var cars: [RushCar] = [RushCar(row: 2, col: redCol, length: 2, isHorizontal: true)]
            occ[2 * 6 + redCol] = 0
            occ[2 * 6 + redCol + 1] = 0

            let targetCount = Int.random(in: 8...11)
            var tries = 0
            while cars.count < targetCount && tries < 180 {
                tries += 1
                let horiz = Double.random(in: 0...1) < 0.48
                let len = Double.random(in: 0...1) < 0.28 ? 3 : 2
                let r = horiz ? Int.random(in: 0...5) : Int.random(in: 0...(6 - len))
                let c = horiz ? Int.random(in: 0...(6 - len)) : Int.random(in: 0...5)
                if horiz && r == 2 { continue }

                var fits = true
                for k in 0..<len {
                    let rr = horiz ? r : r + k
                    let cc = horiz ? c + k : c
                    if occ[rr * 6 + cc] != -1 {
                        fits = false
                        break
                    }
                }
                if !fits { continue }

                let id = cars.count
                cars.append(RushCar(row: r, col: c, length: len, isHorizontal: horiz))
                for k in 0..<len {
                    let rr = horiz ? r : r + k
                    let cc = horiz ? c + k : c
                    occ[rr * 6 + cc] = id
                }
            }

            if let res = solve(cars: cars, maxStates: 16000),
               res.moves >= minMoves && res.moves <= maxMoves {
                return RushLevel(title: "GEN", optimalMoves: res.moves, cars: cars)
            }
        }
        return nil
    }

    // All 8 levels verified via BFS: zero overlaps, exact minimum move counts
    static let campaign: [RushLevel] = [
        RushLevel(title: "LVL 01", optimalMoves: 4, cars: [RushCar(row: 2, col: 0, length: 2, isHorizontal: true), RushCar(row: 5, col: 1, length: 2, isHorizontal: true), RushCar(row: 2, col: 3, length: 2, isHorizontal: false), RushCar(row: 2, col: 2, length: 3, isHorizontal: false), RushCar(row: 4, col: 4, length: 2, isHorizontal: true), RushCar(row: 1, col: 3, length: 3, isHorizontal: true)]),
        RushLevel(title: "LVL 02", optimalMoves: 6, cars: [RushCar(row: 2, col: 0, length: 2, isHorizontal: true), RushCar(row: 3, col: 3, length: 3, isHorizontal: true), RushCar(row: 0, col: 4, length: 2, isHorizontal: true), RushCar(row: 1, col: 3, length: 2, isHorizontal: false), RushCar(row: 0, col: 2, length: 3, isHorizontal: false), RushCar(row: 5, col: 1, length: 3, isHorizontal: true), RushCar(row: 1, col: 4, length: 2, isHorizontal: false)]),
        RushLevel(title: "LVL 03", optimalMoves: 8, cars: [RushCar(row: 2, col: 0, length: 2, isHorizontal: true), RushCar(row: 2, col: 4, length: 2, isHorizontal: false), RushCar(row: 1, col: 3, length: 2, isHorizontal: false), RushCar(row: 3, col: 2, length: 3, isHorizontal: false), RushCar(row: 4, col: 4, length: 2, isHorizontal: true), RushCar(row: 0, col: 0, length: 2, isHorizontal: true), RushCar(row: 0, col: 4, length: 2, isHorizontal: false), RushCar(row: 3, col: 3, length: 2, isHorizontal: false)]),
        RushLevel(title: "LVL 04", optimalMoves: 10, cars: [RushCar(row: 2, col: 2, length: 2, isHorizontal: true), RushCar(row: 3, col: 3, length: 2, isHorizontal: false), RushCar(row: 4, col: 4, length: 2, isHorizontal: true), RushCar(row: 5, col: 3, length: 3, isHorizontal: true), RushCar(row: 1, col: 5, length: 3, isHorizontal: false), RushCar(row: 4, col: 1, length: 2, isHorizontal: true), RushCar(row: 1, col: 1, length: 2, isHorizontal: false), RushCar(row: 0, col: 2, length: 2, isHorizontal: true), RushCar(row: 1, col: 2, length: 2, isHorizontal: true)]),
        RushLevel(title: "LVL 05", optimalMoves: 13, cars: [RushCar(row: 2, col: 2, length: 2, isHorizontal: true), RushCar(row: 4, col: 3, length: 2, isHorizontal: false), RushCar(row: 1, col: 5, length: 3, isHorizontal: false), RushCar(row: 1, col: 1, length: 3, isHorizontal: false), RushCar(row: 3, col: 2, length: 3, isHorizontal: false), RushCar(row: 1, col: 2, length: 3, isHorizontal: true), RushCar(row: 4, col: 4, length: 2, isHorizontal: true), RushCar(row: 5, col: 0, length: 2, isHorizontal: true), RushCar(row: 0, col: 3, length: 2, isHorizontal: true), RushCar(row: 2, col: 0, length: 2, isHorizontal: false)]),
        RushLevel(title: "LVL 06", optimalMoves: 15, cars: [RushCar(row: 2, col: 0, length: 2, isHorizontal: true), RushCar(row: 4, col: 1, length: 2, isHorizontal: true), RushCar(row: 4, col: 0, length: 2, isHorizontal: false), RushCar(row: 1, col: 4, length: 2, isHorizontal: true), RushCar(row: 0, col: 1, length: 2, isHorizontal: false), RushCar(row: 2, col: 5, length: 3, isHorizontal: false), RushCar(row: 5, col: 3, length: 3, isHorizontal: true), RushCar(row: 2, col: 3, length: 2, isHorizontal: false), RushCar(row: 1, col: 2, length: 3, isHorizontal: false), RushCar(row: 0, col: 2, length: 3, isHorizontal: true), RushCar(row: 2, col: 4, length: 2, isHorizontal: false)]),
        RushLevel(title: "LVL 07", optimalMoves: 18, cars: [RushCar(row: 2, col: 0, length: 2, isHorizontal: true), RushCar(row: 5, col: 2, length: 2, isHorizontal: true), RushCar(row: 1, col: 2, length: 2, isHorizontal: true), RushCar(row: 0, col: 2, length: 2, isHorizontal: true), RushCar(row: 3, col: 4, length: 2, isHorizontal: false), RushCar(row: 1, col: 4, length: 2, isHorizontal: true), RushCar(row: 4, col: 1, length: 3, isHorizontal: true), RushCar(row: 5, col: 4, length: 2, isHorizontal: true), RushCar(row: 2, col: 5, length: 3, isHorizontal: false), RushCar(row: 0, col: 0, length: 2, isHorizontal: false), RushCar(row: 2, col: 2, length: 2, isHorizontal: false)]),
        RushLevel(title: "LVL 08", optimalMoves: 22, cars: [RushCar(row: 2, col: 0, length: 2, isHorizontal: true), RushCar(row: 4, col: 4, length: 2, isHorizontal: true), RushCar(row: 4, col: 2, length: 2, isHorizontal: false), RushCar(row: 0, col: 0, length: 3, isHorizontal: true), RushCar(row: 0, col: 5, length: 2, isHorizontal: false), RushCar(row: 1, col: 0, length: 2, isHorizontal: true), RushCar(row: 3, col: 0, length: 2, isHorizontal: false), RushCar(row: 5, col: 4, length: 2, isHorizontal: true), RushCar(row: 0, col: 3, length: 2, isHorizontal: false), RushCar(row: 2, col: 5, length: 2, isHorizontal: false), RushCar(row: 1, col: 4, length: 2, isHorizontal: false), RushCar(row: 2, col: 3, length: 2, isHorizontal: false)])
    ]
}

final class RushHourViewModel: ObservableObject {
    @Published var levelIndex: Int = 0
    @Published var currentLevel: RushLevel
    @Published var cars: [RushCar]
    @Published var selectedCar: Int = 0
    @Published var moves: Int = 0
    @Published var history: [[RushCar]] = []
    @Published var won: Bool = false
    @Published var isBusy: Bool = false
    @Published var hintCar: Int? = nil

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "BFS // FACILE"
    @Published var statusTitle: String = "PORTA L'AUTO ROSSA ALL'USCITA"
    @Published var statusSub: String = "Trascina i veicoli oppure selezionali e usa i tasti direzionali."

    var onWin: (() -> Void)?

    init() {
        let first = RushHourSolver.campaign[0]
        self.currentLevel = first
        self.cars = first.cars
        updateStatusForStart()
    }

    func loadCampaign(index: Int) {
        let clamped = max(0, min(RushHourSolver.campaign.count - 1, index))
        levelIndex = clamped
        currentLevel = RushHourSolver.campaign[clamped]
        reset()
    }

    func nextLevel() {
        loadCampaign(index: (levelIndex + 1) % RushHourSolver.campaign.count)
    }

    func reset() {
        cars = currentLevel.cars
        selectedCar = 0
        moves = 0
        history = []
        won = false
        hintCar = nil
        updateStatusForStart()
    }

    private func updateStatusForStart() {
        statusKind = .neutral
        statusBadge = "\(currentLevel.title) // \(currentLevel.difficulty)"
        statusTitle = "LIBERA L'AUTO ROSSA"
        statusSub = "Minimo BFS certificato: \(currentLevel.optimalMoves) mosse."
    }

    func undo() {
        guard let prev = history.popLast() else { return }
        cars = prev
        moves = max(0, moves - 1)
        won = cars.first?.col == 4
        hintCar = nil
        Haptics.light()
    }

    func moveCar(index: Int, to newPos: Int) {
        guard !won, !isBusy, index >= 0 && index < cars.count else { return }
        let range = RushHourSolver.validRange(for: index, in: cars)
        let clamped = max(range.lowerBound, min(range.upperBound, newPos))
        guard clamped != cars[index].pos else { return }

        history.append(cars)
        cars[index].pos = clamped
        moves += 1
        hintCar = nil
        selectedCar = index

        if cars[0].col == 4 {
            won = true
            Haptics.success()
            onWin?()
            statusKind = .success
            statusBadge = "RISOLTO // \(currentLevel.difficulty)"
            statusTitle = "USCITA LIBERA IN \(moves) MOSSE"
            let diff = moves - currentLevel.optimalMoves
            statusSub = diff == 0
                ? "Soluzione ottima esatta trovata!"
                : "Ottimo BFS: \(currentLevel.optimalMoves) mosse (+\(diff))."
        } else {
            Haptics.light()
        }
    }

    func nudgeSelected(delta: Int) {
        guard selectedCar >= 0 && selectedCar < cars.count else { return }
        moveCar(index: selectedCar, to: cars[selectedCar].pos + delta)
    }

    func requestHint() {
        guard !won, !isBusy else { return }
        isBusy = true
        let snapshot = cars
        statusKind = .info
        statusBadge = "BFS // CALCOLO"
        statusTitle = "RICERCA MOSSA OTTIMA..."
        statusSub = "Esplorazione in ampiezza degli stati raggiungibili."

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let res = RushHourSolver.solve(cars: snapshot, maxStates: 40000)
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isBusy = false
                guard let res = res, let next = res.firstMove else {
                    self.statusKind = .warning
                    self.statusBadge = "BFS // LIMITE"
                    self.statusTitle = "LIMITE STATI RAGGIUNTO"
                    self.statusSub = "Prova ad annullare l'ultima mossa o fai RESET."
                    return
                }
                self.hintCar = next.carIndex
                self.moveCar(index: next.carIndex, to: next.newPos)
                self.hintCar = next.carIndex
                if !self.won {
                    self.statusKind = .info
                    self.statusBadge = "HINT // BFS (\(res.statesExplored) STATI)"
                    self.statusTitle = "MOSSA OTTIMA APPLICATA"
                    self.statusSub = "Mancano \(max(0, res.moves - 1)) mosse all'uscita."
                }
            }
        }
    }

    func generateRandom() {
        guard !isBusy else { return }
        isBusy = true
        statusKind = .info
        statusBadge = "GENERATORE // BFS"
        statusTitle = "GENERAZIONE LIVELLO..."
        statusSub = "Ricerca schema casuale verificato da BFS."

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let generated = RushHourSolver.generate(minMoves: 8, maxMoves: 18)
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isBusy = false
                if let lvl = generated {
                    self.currentLevel = lvl
                    self.reset()
                    Haptics.medium()
                } else {
                    self.statusKind = .warning
                    self.statusBadge = "GENERATORE"
                    self.statusTitle = "RIPROVA TRA UN ATTIMO"
                    self.statusSub = "Nessuno schema nel range trovato al primo tentativo."
                }
            }
        }
    }
}

struct RushHourGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = RushHourViewModel()
    @State private var boardWidth: CGFloat = 320

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "RUSH HOUR", trailingBadge: "BFS 6x6") {
                        dismiss()
                    }

                    levelPicker

                    BrutalistStatStrip(items: [
                        ("MOSSE", "\(vm.moves)"),
                        ("OTT", "\(vm.currentLevel.optimalMoves)"),
                        ("LIVELLO", vm.currentLevel.difficulty)
                    ])

                    boardCard

                    stepControls

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button("ANNULLA") { vm.undo() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface))
                            .disabled(vm.history.isEmpty || vm.isBusy)

                        Button("RESET") {
                            Haptics.light()
                            vm.reset()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .alt))
                        .disabled(vm.isBusy)

                        Button("HINT") { vm.requestHint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink))
                            .disabled(vm.won || vm.isBusy)
                    }

                    HStack(spacing: 8) {
                        Button("GENERA BFS") { vm.generateRandom() }
                            .buttonStyle(BrutalistButtonStyle(variant: .accent, minHeight: 42, fontSize: 11))
                            .disabled(vm.isBusy)

                        if vm.won {
                            Button("PROSSIMO →") {
                                Haptics.light()
                                vm.nextLevel()
                            }
                            .buttonStyle(BrutalistButtonStyle(variant: .success, minHeight: 42, fontSize: 11))
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .rushHour) }
        }
    }

    private var levelPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Array(RushHourSolver.campaign.enumerated()), id: \.offset) { idx, lvl in
                    let active = vm.currentLevel.title == lvl.title && vm.levelIndex == idx
                    Button {
                        Haptics.selection()
                        vm.loadCampaign(index: idx)
                    } label: {
                        Text("\(lvl.title) (\(lvl.optimalMoves))")
                            .font(BrutalistFont.mono(10, weight: .bold))
                            .foregroundColor(active ? theme.onInkColor : theme.palette.ink)
                            .padding(.horizontal, 8)
                            .frame(minHeight: 36)
                            .background(active ? theme.palette.ink : theme.palette.surface)
                            .overlay(Rectangle().strokeBorder(theme.palette.ink, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .disabled(vm.isBusy)
                }
            }
        }
    }

    private var boardCard: some View {
        let cell = max(36, floor(boardWidth / 6.0))
        let side = cell * 6.0

        return HStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                // Background grid
                VStack(spacing: 0) {
                    ForEach(0..<6, id: \.self) { r in
                        HStack(spacing: 0) {
                            ForEach(0..<6, id: \.self) { c in
                                Rectangle()
                                    .fill(r == 2 ? BrutalistColor.accentSoft.opacity(0.45) : BrutalistColor.paperAlt)
                                    .frame(width: cell, height: cell)
                                    .overlay(Rectangle().strokeBorder(BrutalistColor.ink.opacity(0.22), lineWidth: 1))
                            }
                        }
                    }
                }

                // Vehicles
                ForEach(Array(vm.cars.enumerated()), id: \.offset) { idx, car in
                    RushCarBlockView(
                        car: car,
                        index: idx,
                        cell: cell,
                        isSelected: vm.selectedCar == idx,
                        isHint: vm.hintCar == idx,
                        validRange: RushHourSolver.validRange(for: idx, in: vm.cars),
                        onSelect: {
                            Haptics.selection()
                            vm.selectedCar = idx
                        },
                        onMove: { newPos in
                            vm.moveCar(index: idx, to: newPos)
                        }
                    )
                }
            }
            .frame(width: side, height: side)
            .overlay(Rectangle().strokeBorder(BrutalistColor.ink, lineWidth: 3))
            .overlay(alignment: .trailing) {
                // Cut-out exit indicator on row 2
                Rectangle()
                    .fill(BrutalistColor.accent)
                    .frame(width: 4, height: cell - 4)
                    .offset(x: 1, y: -cell * 0.5)
            }

            // Exit arrow tag
            VStack {
                Spacer().frame(height: cell * 2)
                Text("→")
                    .font(BrutalistFont.mono(16, weight: .black))
                    .foregroundColor(BrutalistColor.accent)
                    .frame(width: 22, height: cell)
                Spacer()
            }
            .frame(height: side)
        }
        .frame(maxWidth: .infinity)
        .readWidth { w in
            let usable = max(216, w - 28)
            if abs(usable - boardWidth) > 0.5 { boardWidth = usable }
        }
        .padding(8)
        .brutalistBox(fill: BrutalistColor.surface, border: BrutalistColor.ink, lineWidth: 2)
    }

    @ViewBuilder
    private var stepControls: some View {
        if vm.selectedCar >= 0 && vm.selectedCar < vm.cars.count {
            let car = vm.cars[vm.selectedCar]
            let range = RushHourSolver.validRange(for: vm.selectedCar, in: vm.cars)
            HStack(spacing: 8) {
                Button(car.isHorizontal ? "← SINISTRA" : "↑ SU") {
                    vm.nudgeSelected(delta: -1)
                }
                .buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 40, fontSize: 11))
                .disabled(car.pos <= range.lowerBound || vm.won || vm.isBusy)

                Button(car.isHorizontal ? "DESTRA →" : "GIU ↓") {
                    vm.nudgeSelected(delta: 1)
                }
                .buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 40, fontSize: 11))
                .disabled(car.pos >= range.upperBound || vm.won || vm.isBusy)
            }
        }
    }
}

private struct RushCarBlockView: View {
    let car: RushCar
    let index: Int
    let cell: CGFloat
    let isSelected: Bool
    let isHint: Bool
    let validRange: ClosedRange<Int>
    let onSelect: () -> Void
    let onMove: (Int) -> Void

    @State private var dragOffset: CGFloat = 0

    private var fillColor: Color {
        if index == 0 { return BrutalistColor.accent }
        let palette: [Color] = [
            Color(red: 36 / 255, green: 68 / 255, blue: 102 / 255),
            Color(red: 47 / 255, green: 99 / 255, blue: 72 / 255),
            Color(red: 138 / 255, green: 102 / 255, blue: 42 / 255),
            Color(red: 90 / 255, green: 87 / 255, blue: 79 / 255),
            Color(red: 50 / 255, green: 50 / 255, blue: 50 / 255),
            Color(red: 104 / 255, green: 63 / 255, blue: 92 / 255)
        ]
        return palette[(index - 1) % palette.count]
    }

    var body: some View {
        let pad: CGFloat = 3
        let w = (car.isHorizontal ? CGFloat(car.length) * cell : cell) - pad * 2
        let h = (car.isHorizontal ? cell : CGFloat(car.length) * cell) - pad * 2
        let baseX = CGFloat(car.col) * cell + pad
        let baseY = CGFloat(car.row) * cell + pad
        let minDelta = CGFloat(validRange.lowerBound - car.pos) * cell
        let maxDelta = CGFloat(validRange.upperBound - car.pos) * cell
        let clampedOffset = max(minDelta, min(maxDelta, dragOffset))
        let offX = car.isHorizontal ? baseX + clampedOffset : baseX
        let offY = car.isHorizontal ? baseY : baseY + clampedOffset

        ZStack {
            Rectangle().fill(fillColor)
            if index == 0 {
                Text("→")
                    .font(BrutalistFont.mono(cell * 0.44, weight: .black))
                    .foregroundColor(BrutalistColor.onAccent)
            } else {
                Text(car.isHorizontal ? "↔" : "↕")
                    .font(BrutalistFont.mono(cell * 0.34, weight: .bold))
                    .foregroundColor(Color.white.opacity(0.86))
            }
        }
        .frame(width: w, height: h)
        .overlay(
            Rectangle().strokeBorder(
                isHint ? BrutalistColor.infoBlue : (isSelected ? Color.white : BrutalistColor.ink),
                lineWidth: isHint ? 3.5 : (isSelected ? 3 : 2)
            )
        )
        .overlay(
            Rectangle().strokeBorder(BrutalistColor.ink, lineWidth: isSelected ? 1 : 0)
                .padding(isSelected ? -1 : 0)
        )
        .offset(x: offX, y: offY)
        .contentShape(Rectangle())
        .onTapGesture {
            onSelect()
        }
        .highPriorityGesture(
            DragGesture(minimumDistance: 5)
                .onChanged { value in
                    onSelect()
                    dragOffset = car.isHorizontal ? value.translation.width : value.translation.height
                }
                .onEnded { value in
                    let raw = car.isHorizontal ? value.translation.width : value.translation.height
                    let clamped = max(minDelta, min(maxDelta, raw))
                    let deltaCells = Int((clamped / cell).rounded())
                    dragOffset = 0
                    if deltaCells != 0 {
                        onMove(car.pos + deltaCells)
                    }
                }
        )
    }
}
