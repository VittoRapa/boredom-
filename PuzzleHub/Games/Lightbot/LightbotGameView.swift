import SwiftUI
import Combine

enum BotCmd: String, CaseIterable, Identifiable {
    case forward = "↑"
    case left = "↺"
    case right = "↻"
    case light = "◉"
    case callP1 = "P1"
    case ifWallTurn = "IF■"
    case ifLight = "IF◉"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .forward: return "AVANTI"
        case .left: return "SX"
        case .right: return "DX"
        case .light: return "LUCE"
        case .callP1: return "P1"
        case .ifWallTurn: return "SE MURO:DX"
        case .ifLight: return "SE ●:LUCE"
        }
    }
}

struct LightbotLevel: Identifiable {
    let id: Int
    let title: String
    let rows: [String] // # wall, . floor, * lamp
    let startR: Int
    let startC: Int
    let startDir: Int // 0=E, 1=S, 2=W, 3=N
    let mainBudget: Int
    let p1Budget: Int
    let hintMain: [BotCmd]
    let hintP1: [BotCmd]

    static let campaign: [LightbotLevel] = [
        LightbotLevel(
            id: 0, title: "01 DRITTO",
            rows: ["#####", "#####", "...*#", "#####", "#####"],
            startR: 2, startC: 0, startDir: 0, mainBudget: 6, p1Budget: 0,
            hintMain: [.forward, .forward, .forward, .light], hintP1: []
        ),
        LightbotLevel(
            id: 1, title: "02 ANGOLO",
            rows: ["#####", "#..*#", "#.#.#", "#...#", "#####"],
            startR: 3, startC: 1, startDir: 0, mainBudget: 8, p1Budget: 0,
            hintMain: [.forward, .forward, .left, .forward, .forward, .light], hintP1: []
        ),
        LightbotLevel(
            id: 2, title: "03 PROC P1",
            rows: ["#####", "#####", ".*.*.", "#####", "#####"],
            startR: 2, startC: 0, startDir: 0, mainBudget: 4, p1Budget: 4,
            hintMain: [.callP1, .callP1], hintP1: [.forward, .light, .forward]
        ),
        LightbotLevel(
            id: 3, title: "04 CORRIDOIO",
            rows: ["#####", ".*.*.", "#####", "#####", "#####"],
            startR: 1, startC: 0, startDir: 0, mainBudget: 4, p1Budget: 4,
            hintMain: [.callP1, .forward, .callP1], hintP1: [.forward, .light]
        ),
        LightbotLevel(
            id: 4, title: "05 QUADRATO",
            rows: ["#####", "#..*#", "#.#.#", "#*..#", "#####"],
            startR: 1, startC: 1, startDir: 0, mainBudget: 6, p1Budget: 5,
            hintMain: [.callP1, .callP1, .callP1, .callP1], hintP1: [.forward, .forward, .light, .right]
        ),
        LightbotLevel(
            id: 5, title: "06 IF MURO",
            rows: ["#####", "#..*#", "###.#", "#.*.#", "#####"],
            startR: 1, startC: 1, startDir: 0, mainBudget: 6, p1Budget: 4,
            hintMain: [.callP1, .callP1, .callP1, .callP1, .callP1, .callP1],
            hintP1: [.forward, .ifLight, .ifWallTurn]
        ),
        LightbotLevel(
            id: 6, title: "07 LOOP 4",
            rows: ["#####", "#*.*#", "#.#.#", "#*.*#", "#####"],
            startR: 3, startC: 1, startDir: 0, mainBudget: 4, p1Budget: 5,
            hintMain: [.callP1, .callP1, .callP1, .callP1],
            hintP1: [.light, .forward, .forward, .left]
        )
    ]
}

final class LightbotViewModel: ObservableObject {
    @Published var levelIndex: Int = 0
    @Published var mainProgram: [BotCmd] = []
    @Published var p1Program: [BotCmd] = []
    @Published var editingP1: Bool = false

    @Published var botR: Int = 0
    @Published var botC: Int = 0
    @Published var botDir: Int = 0
    @Published var litLamps: Set<Int> = []
    @Published var isRunning: Bool = false
    @Published var won: Bool = false

    @Published var statusKind: StatusKind = .neutral
    @Published var statusBadge: String = "LIGHTBOT // 01"
    @Published var statusTitle: String = "ACCENDI TUTTE LE LAMPADE"
    @Published var statusSub: String = "Aggiungi comandi in MAIN (o P1) e premi ESEGUI."

    private var runToken = 0
    var onWin: (() -> Void)?

    init() {
        load(index: 0)
    }

    var level: LightbotLevel { LightbotLevel.campaign[levelIndex] }

    var totalLamps: Int {
        var count = 0
        for row in level.rows {
            for ch in row where ch == "*" { count += 1 }
        }
        return count
    }

    func load(index: Int) {
        runToken += 1
        let clamped = max(0, min(LightbotLevel.campaign.count - 1, index))
        levelIndex = clamped
        mainProgram = []
        p1Program = []
        editingP1 = false
        resetRobot()
        won = false
        statusKind = .neutral
        statusBadge = "LIGHTBOT // \(level.title)"
        statusTitle = "ACCENDI TUTTE LE LAMPADE (\(totalLamps))"
        statusSub = level.p1Budget > 0 ? "Usa la procedura P1 per riutilizzare sequenze!" : "Costruisci il percorso passo dopo passo."
    }

    func resetRobot() {
        runToken += 1
        isRunning = false
        botR = level.startR
        botC = level.startC
        botDir = level.startDir
        litLamps = []
    }

    func addCommand(_ cmd: BotCmd) {
        guard !isRunning, !won else { return }
        if editingP1 && level.p1Budget > 0 {
            guard cmd != .callP1, p1Program.count < level.p1Budget else { return }
            p1Program.append(cmd)
        } else {
            guard mainProgram.count < level.mainBudget else { return }
            mainProgram.append(cmd)
        }
        Haptics.selection()
    }

    func removeLast() {
        guard !isRunning else { return }
        if editingP1 && !p1Program.isEmpty {
            p1Program.removeLast()
        } else if !editingP1 && !mainProgram.isEmpty {
            mainProgram.removeLast()
        }
        Haptics.light()
    }

    func loadHint() {
        guard !isRunning else { return }
        mainProgram = level.hintMain
        p1Program = level.hintP1
        resetRobot()
        Haptics.selection()
        statusKind = .info
        statusBadge = "HINT"
        statusTitle = "PROGRAMMA ESEMPIO CARICATO"
        statusSub = "Premi ESEGUI per vederlo funzionare!"
    }

    func run() {
        guard !isRunning, !mainProgram.isEmpty else { return }
        resetRobot()
        isRunning = true
        runToken += 1
        let token = runToken

        var stack: [BotCmd] = mainProgram.reversed()
        let p1Copy = p1Program
        let lvl = level
        let dirs = [(0, 1), (1, 0), (0, -1), (-1, 0)]

        func tick(steps: Int) {
            guard self.runToken == token else { return }
            if stack.isEmpty || steps >= 64 {
                self.isRunning = false
                if self.litLamps.count == self.totalLamps {
                    self.won = true
                    Haptics.success()
                    self.onWin?()
                    self.statusKind = .success
                    self.statusBadge = "PROGRAMMA RIUSCITO"
                    self.statusTitle = "TUTTE LE LAMPADE ACCESE!"
                    self.statusSub = "Istruzioni eseguite: \(steps)."
                } else {
                    Haptics.error()
                    self.statusKind = .error
                    self.statusBadge = "INCOMPLETO"
                    self.statusTitle = "ACCESE \(self.litLamps.count)/\(self.totalLamps)"
                    self.statusSub = "Modifica i blocchi e riprova."
                }
                return
            }

            let cmd = stack.removeLast()
            switch cmd {
            case .forward:
                let nr = self.botR + dirs[self.botDir].0
                let nc = self.botC + dirs[self.botDir].1
                if nr >= 0 && nr < 5 && nc >= 0 && nc < 5 && Self.char(in: lvl.rows, r: nr, c: nc) != "#" {
                    self.botR = nr
                    self.botC = nc
                }
            case .left:
                self.botDir = (self.botDir + 3) % 4
            case .right:
                self.botDir = (self.botDir + 1) % 4
            case .light:
                if Self.char(in: lvl.rows, r: self.botR, c: self.botC) == "*" {
                    self.litLamps.insert(self.botR * 5 + self.botC)
                }
            case .ifLight:
                if Self.char(in: lvl.rows, r: self.botR, c: self.botC) == "*" {
                    self.litLamps.insert(self.botR * 5 + self.botC)
                }
            case .ifWallTurn:
                let nr = self.botR + dirs[self.botDir].0
                let nc = self.botC + dirs[self.botDir].1
                let blocked = nr < 0 || nr >= 5 || nc < 0 || nc >= 5 || Self.char(in: lvl.rows, r: nr, c: nc) == "#"
                if blocked {
                    self.botDir = (self.botDir + 1) % 4
                }
            case .callP1:
                for sub in p1Copy.reversed() {
                    stack.append(sub)
                }
            }

            let delay: Double = ThemeStore.shared.minimalMotion ? 0.08 : 0.16
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                tick(steps: steps + 1)
            }
        }

        tick(steps: 0)
    }

    static func char(in rows: [String], r: Int, c: Int) -> Character {
        let chars = Array(rows[r])
        return c < chars.count ? chars[c] : "#"
    }

    var botArrow: String {
        switch botDir {
        case 0: return "▶"
        case 1: return "▼"
        case 2: return "◀"
        default: return "▲"
        }
    }
}

struct LightbotGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = LightbotViewModel()
    @State private var boardWidth: CGFloat = 310

    var body: some View {
        let p = theme.palette
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "LIGHTBOT", trailingBadge: "CODICE") {
                        dismiss()
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(LightbotLevel.campaign.enumerated()), id: \.offset) { idx, lvl in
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

                    boardView

                    if vm.level.p1Budget > 0 {
                        BrutalistSegmented(
                            options: [(false, "MAIN (\(vm.mainProgram.count)/\(vm.level.mainBudget))"), (true, "P1 (\(vm.p1Program.count)/\(vm.level.p1Budget))")],
                            selection: $vm.editingP1,
                            height: 36,
                            fontSize: 10
                        )
                    }

                    programDisplay

                    commandPalette

                    BrutalistStatusBox(
                        kind: vm.statusKind,
                        badge: vm.statusBadge,
                        title: vm.statusTitle,
                        subtitle: vm.statusSub
                    )

                    HStack(spacing: 8) {
                        Button("⌫") { vm.removeLast() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface))
                            .frame(width: 56)
                        Button("HINT") { vm.loadHint() }
                            .buttonStyle(BrutalistButtonStyle(variant: .alt))
                        Button("ESEGUI ▶") { vm.run() }
                            .buttonStyle(BrutalistButtonStyle(variant: .accent))
                            .disabled(vm.isRunning || vm.mainProgram.isEmpty)
                    }

                    if vm.won {
                        Button("PROSSIMO LIVELLO →") {
                            vm.load(index: (vm.levelIndex + 1) % LightbotLevel.campaign.count)
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .success))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .lightbot) }
        }
    }

    private var boardView: some View {
        let p = theme.palette
        let cell = max(44, floor(boardWidth / 5.0))

        return VStack(spacing: 0) {
            ForEach(0..<5, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<5, id: \.self) { c in
                        let ch = LightbotViewModel.char(in: vm.level.rows, r: r, c: c)
                        let isWall = ch == "#"
                        let isLamp = ch == "*"
                        let isLit = vm.litLamps.contains(r * 5 + c)
                        let isBot = vm.botR == r && vm.botC == c

                        ZStack {
                            if isWall {
                                p.ink
                            } else if isLit {
                                p.successSoft
                            } else if isLamp {
                                theme.accentSoftColor
                            } else {
                                p.surface
                            }

                            if isLamp {
                                Circle()
                                    .fill(isLit ? p.success : theme.accentColor.opacity(0.45))
                                    .frame(width: cell * 0.44, height: cell * 0.44)
                                    .overlay(Circle().strokeBorder(p.ink, lineWidth: 1.5))
                            }

                            if isBot {
                                Text(vm.botArrow)
                                    .font(.system(size: cell * 0.48, weight: .black))
                                    .foregroundColor(p.ink)
                            }
                        }
                        .frame(width: cell, height: cell)
                        .overlay(Rectangle().strokeBorder(p.ink.opacity(0.3), lineWidth: 1))
                    }
                }
            }
        }
        .frame(width: cell * 5)
        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(8)
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
    }

    private var programDisplay: some View {
        let p = theme.palette
        let cmds = vm.editingP1 ? vm.p1Program : vm.mainProgram
        let cap = vm.editingP1 ? vm.level.p1Budget : vm.level.mainBudget

        return VStack(alignment: .leading, spacing: 4) {
            Text(vm.editingP1 ? "PROCEDURA P1 (\(cmds.count)/\(cap))" : "MAIN (\(cmds.count)/\(cap))")
                .font(BrutalistFont.mono(10, weight: .bold))
                .foregroundColor(p.muted)
            HStack(spacing: 4) {
                if cmds.isEmpty {
                    Text("VUOTO — tocca i comandi sotto")
                        .font(BrutalistFont.mono(10, weight: .regular))
                        .foregroundColor(p.muted)
                } else {
                    ForEach(Array(cmds.enumerated()), id: \.offset) { _, cmd in
                        Text(cmd.rawValue)
                            .font(BrutalistFont.mono(12, weight: .black))
                            .foregroundColor(theme.onInkColor)
                            .padding(.horizontal, 6)
                            .frame(minHeight: 30)
                            .background(cmd == .callP1 ? theme.accentColor : p.ink)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(8)
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
    }

    private var commandPalette: some View {
        let allowed: [BotCmd] = {
            var base: [BotCmd] = [.forward, .left, .right, .light]
            if vm.level.p1Budget > 0 && !vm.editingP1 { base.append(.callP1) }
            if vm.level.id >= 5 {
                base.append(.ifLight)
                base.append(.ifWallTurn)
            }
            return base
        }()

        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
            ForEach(allowed) { cmd in
                Button {
                    vm.addCommand(cmd)
                } label: {
                    VStack(spacing: 1) {
                        Text(cmd.rawValue)
                            .font(BrutalistFont.mono(14, weight: .black))
                        Text(cmd.label)
                            .font(BrutalistFont.mono(8, weight: .bold))
                    }
                    .foregroundColor(theme.palette.ink)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .brutalistBox(fill: theme.palette.surface, border: theme.palette.ink, lineWidth: 1.5)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
