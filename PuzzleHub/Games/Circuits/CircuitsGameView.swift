import SwiftUI
import Combine

enum LogicGate: String, CaseIterable, Identifiable {
    case and = "AND"
    case or = "OR"
    case xor = "XOR"
    case nand = "NAND"
    case nor = "NOR"
    case not = "NOT"
    case buf = "BUF"

    var id: String { rawValue }

    func eval2(_ a: Int, _ b: Int) -> Int {
        switch self {
        case .and: return a & b
        case .or: return a | b
        case .xor: return a ^ b
        case .nand: return (a & b) ^ 1
        case .nor: return (a | b) ^ 1
        case .not: return a ^ 1
        case .buf: return a
        }
    }

    func eval1(_ a: Int) -> Int {
        self == .not ? (a ^ 1) : a
    }

    static let binaryOptions: [LogicGate] = [.and, .or, .xor, .nand, .nor]
    static let unaryOptions: [LogicGate] = [.not, .buf]
}

struct CircuitSlot: Identifiable {
    let id: Int
    let label: String
    let isUnary: Bool
    let options: [LogicGate]
    let solution: LogicGate
}

struct CircuitLevel: Identifiable {
    let id: Int
    let title: String
    let inputNames: [String]
    let slots: [CircuitSlot]
    let description: String
    let targetOutput: ([Int]) -> Int
    let evaluate: ([LogicGate], [Int]) -> Int

    static let campaign: [CircuitLevel] = [
        CircuitLevel(
            id: 0,
            title: "01 AND",
            inputNames: ["A", "B"],
            slots: [CircuitSlot(id: 0, label: "G1", isUnary: false, options: [.and, .or, .xor], solution: .and)],
            description: "Output 1 solo quando A=1 e B=1.",
            targetOutput: { x in x[0] & x[1] },
            evaluate: { g, x in g[0].eval2(x[0], x[1]) }
        ),
        CircuitLevel(
            id: 1,
            title: "02 NAND",
            inputNames: ["A", "B"],
            slots: [
                CircuitSlot(id: 0, label: "G1", isUnary: false, options: [.and, .or, .xor], solution: .and),
                CircuitSlot(id: 1, label: "G2", isUnary: true, options: [.buf, .not], solution: .not)
            ],
            description: "Costruisci NAND usando due porte: G2(G1(A, B)).",
            targetOutput: { x in (x[0] & x[1]) ^ 1 },
            evaluate: { g, x in g[1].eval1(g[0].eval2(x[0], x[1])) }
        ),
        CircuitLevel(
            id: 2,
            title: "03 NOR",
            inputNames: ["A", "B"],
            slots: [
                CircuitSlot(id: 0, label: "G1", isUnary: false, options: [.and, .or, .xor], solution: .or),
                CircuitSlot(id: 1, label: "G2", isUnary: true, options: [.buf, .not], solution: .not)
            ],
            description: "Output 1 solo quando entrambi gli input sono 0: G2(G1(A, B)).",
            targetOutput: { x in (x[0] | x[1]) ^ 1 },
            evaluate: { g, x in g[1].eval1(g[0].eval2(x[0], x[1])) }
        ),
        CircuitLevel(
            id: 3,
            title: "04 XOR SINTESI",
            inputNames: ["A", "B"],
            slots: [
                CircuitSlot(id: 0, label: "G1", isUnary: false, options: [.and, .or, .nand], solution: .or),
                CircuitSlot(id: 1, label: "G2", isUnary: false, options: [.and, .or, .nand], solution: .nand),
                CircuitSlot(id: 2, label: "G3", isUnary: false, options: [.and, .or, .nor], solution: .and)
            ],
            description: "Costruisci XOR senza usare la porta XOR: G3(G1(A,B), G2(A,B)).",
            targetOutput: { x in x[0] ^ x[1] },
            evaluate: { g, x in g[2].eval2(g[0].eval2(x[0], x[1]), g[1].eval2(x[0], x[1])) }
        ),
        CircuitLevel(
            id: 4,
            title: "05 XNOR",
            inputNames: ["A", "B"],
            slots: [
                CircuitSlot(id: 0, label: "G1", isUnary: false, options: [.and, .or, .nand], solution: .or),
                CircuitSlot(id: 1, label: "G2", isUnary: false, options: [.and, .or, .nand], solution: .nand),
                CircuitSlot(id: 2, label: "G3", isUnary: false, options: [.and, .or], solution: .and),
                CircuitSlot(id: 3, label: "G4", isUnary: true, options: [.buf, .not], solution: .not)
            ],
            description: "Uguaglianza (1 quando A == B): G4(G3(G1(A,B), G2(A,B))).",
            targetOutput: { x in (x[0] ^ x[1]) ^ 1 },
            evaluate: { g, x in g[3].eval1(g[2].eval2(g[0].eval2(x[0], x[1]), g[1].eval2(x[0], x[1]))) }
        ),
        CircuitLevel(
            id: 5,
            title: "06 A AND NOT B",
            inputNames: ["A", "B"],
            slots: [
                CircuitSlot(id: 0, label: "G1(B)", isUnary: true, options: [.buf, .not], solution: .not),
                CircuitSlot(id: 1, label: "G2", isUnary: false, options: [.and, .or, .xor], solution: .and)
            ],
            description: "Output 1 solo quando A=1 e B=0: G2(A, G1(B)).",
            targetOutput: { x in x[0] & (x[1] ^ 1) },
            evaluate: { g, x in g[1].eval2(x[0], g[0].eval1(x[1])) }
        ),
        CircuitLevel(
            id: 6,
            title: "07 MAGGIORANZA",
            inputNames: ["A", "B", "C"],
            slots: [
                CircuitSlot(id: 0, label: "G1(A,B)", isUnary: false, options: [.and, .or, .xor], solution: .and),
                CircuitSlot(id: 1, label: "G2(B,C)", isUnary: false, options: [.and, .or, .xor], solution: .and),
                CircuitSlot(id: 2, label: "G3(G1,G2)", isUnary: false, options: [.and, .or], solution: .or),
                CircuitSlot(id: 3, label: "OUT(G3, A&C)", isUnary: false, options: [.and, .or], solution: .or)
            ],
            description: "Output 1 se almeno due input tra A, B, C sono 1.",
            targetOutput: { x in (x[0] + x[1] + x[2]) >= 2 ? 1 : 0 },
            evaluate: { g, x in g[3].eval2(g[2].eval2(g[0].eval2(x[0], x[1]), g[1].eval2(x[1], x[2])), x[0] & x[2]) }
        ),
        CircuitLevel(
            id: 7,
            title: "08 PARITA 3-BIT",
            inputNames: ["A", "B", "C"],
            slots: [
                CircuitSlot(id: 0, label: "G1(A,B)", isUnary: false, options: [.and, .or, .xor, .nand], solution: .xor),
                CircuitSlot(id: 1, label: "G2(G1,C)", isUnary: false, options: [.and, .or, .xor, .nor], solution: .xor)
            ],
            description: "Output 1 se il numero di input a 1 è dispari.",
            targetOutput: { x in x[0] ^ x[1] ^ x[2] },
            evaluate: { g, x in g[1].eval2(g[0].eval2(x[0], x[1]), x[2]) }
        )
    ]
}

final class CircuitsViewModel: ObservableObject {
    @Published var levelIndex: Int = 0
    @Published var selectedGates: [LogicGate] = []
    @Published var won: Bool = false

    var onWin: (() -> Void)?

    init() {
        load(index: 0)
    }

    var level: CircuitLevel { CircuitLevel.campaign[levelIndex] }

    func load(index: Int) {
        let clamped = max(0, min(CircuitLevel.campaign.count - 1, index))
        levelIndex = clamped
        selectedGates = CircuitLevel.campaign[clamped].slots.map { slot in
            // Pick a wrong default so the level doesn't start already solved
            slot.options.first(where: { $0 != slot.solution }) ?? slot.options[0]
        }
        won = false
    }

    func cycleGate(slotIndex: Int) {
        guard !won, slotIndex < level.slots.count else { return }
        let opts = level.slots[slotIndex].options
        let cur = selectedGates[slotIndex]
        let nextIdx = ((opts.firstIndex(of: cur) ?? 0) + 1) % opts.count
        selectedGates[slotIndex] = opts[nextIdx]
        Haptics.selection()
        checkTruthTable()
    }

    func hint() {
        guard !won else { return }
        for i in 0..<level.slots.count where selectedGates[i] != level.slots[i].solution {
            selectedGates[i] = level.slots[i].solution
            Haptics.medium()
            checkTruthTable()
            return
        }
    }

    var truthRows: [(inputs: [Int], target: Int, actual: Int)] {
        let n = level.inputNames.count
        let total = 1 << n
        return (0..<total).map { mask in
            let bits = (0..<n).map { (mask >> (n - 1 - $0)) & 1 }
            return (bits, level.targetOutput(bits), level.evaluate(selectedGates, bits))
        }
    }

    var matchCount: Int {
        truthRows.filter { $0.target == $0.actual }.count
    }

    private func checkTruthTable() {
        if matchCount == truthRows.count {
            won = true
            Haptics.success()
            onWin?()
        }
    }
}

struct CircuitsGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = CircuitsViewModel()

    var body: some View {
        let p = theme.palette
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "CIRCUITI", trailingBadge: "LOGIC") {
                        dismiss()
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(CircuitLevel.campaign.enumerated()), id: \.offset) { idx, lvl in
                                let active = vm.levelIndex == idx
                                Button {
                                    Haptics.selection()
                                    vm.load(index: idx)
                                } label: {
                                    Text(lvl.title)
                                        .font(BrutalistFont.mono(10, weight: .bold))
                                        .foregroundColor(active ? theme.onInkColor : p.ink)
                                        .padding(.horizontal, 8)
                                        .frame(minHeight: 36)
                                        .background(active ? p.ink : p.surface)
                                        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 1.5))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    BrutalistStatusBox(
                        kind: vm.won ? .success : .neutral,
                        badge: vm.won ? "TABELLA VERIFICATA" : "SFIDA // \(vm.level.title)",
                        title: vm.won ? "CIRCUITO CORRETTO!" : "IMPOSTA LE PORTE LOGICHE",
                        subtitle: vm.level.description
                    )

                    // Gate slots
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(Array(vm.level.slots.enumerated()), id: \.offset) { idx, slot in
                            let current = idx < vm.selectedGates.count ? vm.selectedGates[idx] : slot.options[0]
                            Button {
                                vm.cycleGate(slotIndex: idx)
                            } label: {
                                VStack(spacing: 4) {
                                    Text(slot.label)
                                        .font(BrutalistFont.mono(10, weight: .bold))
                                        .foregroundColor(p.muted)
                                    Text(current.rawValue)
                                        .font(BrutalistFont.display(20, weight: .black))
                                        .foregroundColor(theme.onAccentColor)
                                        .frame(maxWidth: .infinity, minHeight: 40)
                                        .background(theme.accentColor)
                                        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 1.5))
                                    Text("TOCCA PER CAMBIARE")
                                        .font(BrutalistFont.mono(8, weight: .bold))
                                        .foregroundColor(p.muted)
                                }
                                .padding(8)
                                .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Live Truth Table
                    VStack(spacing: 0) {
                        HStack {
                            ForEach(vm.level.inputNames, id: \.self) { name in
                                Text(name)
                                    .frame(maxWidth: .infinity)
                            }
                            Text("OUT")
                                .frame(maxWidth: .infinity)
                            Text("TARGET")
                                .frame(maxWidth: .infinity)
                            Text("OK")
                                .frame(width: 34)
                        }
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .foregroundColor(theme.onInkColor)
                        .padding(.vertical, 6)
                        .background(p.ink)

                        ForEach(Array(vm.truthRows.enumerated()), id: \.offset) { _, row in
                            let ok = row.target == row.actual
                            HStack {
                                ForEach(Array(row.inputs.enumerated()), id: \.offset) { _, b in
                                    Text("\(b)")
                                        .foregroundColor(b == 1 ? theme.accentColor : p.muted)
                                        .frame(maxWidth: .infinity)
                                }
                                Text("\(row.actual)")
                                    .fontWeight(.black)
                                    .foregroundColor(ok ? p.success : theme.accentColor)
                                    .frame(maxWidth: .infinity)
                                Text("\(row.target)")
                                    .foregroundColor(p.ink)
                                    .frame(maxWidth: .infinity)
                                Text(ok ? "✓" : "×")
                                    .fontWeight(.black)
                                    .foregroundColor(ok ? p.success : theme.accentColor)
                                    .frame(width: 34)
                            }
                            .font(BrutalistFont.mono(12, weight: .bold))
                            .padding(.vertical, 6)
                            .background(ok ? p.successSoft.opacity(0.45) : p.surface.opacity(0.6))
                            .overlay(alignment: .bottom) {
                                Rectangle().fill(p.ink.opacity(0.2)).frame(height: 1)
                            }
                        }
                    }
                    .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))

                    HStack(spacing: 8) {
                        Button("HINT") { vm.hint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink))
                            .disabled(vm.won)
                        if vm.won {
                            Button("PROSSIMO →") {
                                vm.load(index: (vm.levelIndex + 1) % CircuitLevel.campaign.count)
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
            vm.onWin = { stats.recordWin(for: .circuits) }
        }
    }
}
