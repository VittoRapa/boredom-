import SwiftUI
import Combine

enum MastermindThemeMode: String, CaseIterable, Identifiable {
    case colors = "COLORI"
    case numbers = "NUMERI"
    case symbols = "SIMBOLI"

    var id: String { rawValue }
}

struct MastermindGuess: Identifiable {
    let id = UUID()
    let code: [Int]
    let blacks: Int
    let whites: Int
}

final class MastermindViewModel: ObservableObject {
    @Published var mode: MastermindThemeMode = .colors
    @Published var allowRepeats: Bool = true
    @Published var secret: [Int] = []
    @Published var guesses: [MastermindGuess] = []
    @Published var draft: [Int] = []
    @Published var won: Bool = false
    @Published var lost: Bool = false

    let codeLen = 4
    let alphabetSize = 6
    let maxAttempts = 10
    var onWin: (() -> Void)?

    init() {
        newGame()
    }

    func newGame() {
        if allowRepeats {
            secret = (0..<codeLen).map { _ in Int.random(in: 0..<alphabetSize) }
        } else {
            secret = Array((0..<alphabetSize).shuffled().prefix(codeLen))
        }
        guesses = []
        draft = []
        won = false
        lost = false
    }

    func addSymbol(_ s: Int) {
        guard !won, !lost, draft.count < codeLen else { return }
        if !allowRepeats && draft.contains(s) { return }
        draft.append(s)
        Haptics.selection()
    }

    func backspace() {
        guard !draft.isEmpty else { return }
        draft.removeLast()
        Haptics.light()
    }

    func submit() {
        guard !won, !lost, draft.count == codeLen else { return }
        let fb = evaluate(guess: draft, secret: secret)
        guesses.append(MastermindGuess(code: draft, blacks: fb.blacks, whites: fb.whites))
        draft = []
        if fb.blacks == codeLen {
            won = true
            Haptics.success()
            onWin?()
        } else if guesses.count >= maxAttempts {
            lost = true
            Haptics.error()
        } else {
            Haptics.medium()
        }
    }

    private func evaluate(guess: [Int], secret: [Int]) -> (blacks: Int, whites: Int) {
        var blacks = 0
        var sCount = [Int](repeating: 0, count: alphabetSize)
        var gCount = [Int](repeating: 0, count: alphabetSize)
        for i in 0..<codeLen {
            if guess[i] == secret[i] {
                blacks += 1
            } else {
                sCount[secret[i]] += 1
                gCount[guess[i]] += 1
            }
        }
        var whites = 0
        for v in 0..<alphabetSize {
            whites += min(sCount[v], gCount[v])
        }
        return (blacks, whites)
    }

    static func symbolColor(_ idx: Int) -> Color {
        let colors: [Color] = [
            Color(red: 209 / 255, green: 49 / 255, blue: 21 / 255),
            Color(red: 24 / 255, green: 102 / 255, blue: 214 / 255),
            Color(red: 30 / 255, green: 142 / 255, blue: 82 / 255),
            Color(red: 218 / 255, green: 152 / 255, blue: 12 / 255),
            Color(red: 138 / 255, green: 62 / 255, blue: 204 / 255),
            Color(red: 22 / 255, green: 142 / 255, blue: 158 / 255)
        ]
        return colors[idx % colors.count]
    }

    func label(for idx: Int) -> String {
        switch mode {
        case .colors: return "\(idx + 1)"
        case .numbers: return "\(idx + 1)"
        case .symbols:
            let syms = ["▲", "●", "■", "◆", "★", "✦"]
            return syms[idx % syms.count]
        }
    }
}

struct MastermindGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = MastermindViewModel()

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "MASTERMIND", trailingBadge: "\(vm.guesses.count)/\(vm.maxAttempts)") {
                        dismiss()
                    }

                    BrutalistSegmented(
                        options: MastermindThemeMode.allCases.map { ($0, "[\($0.rawValue)]") },
                        selection: $vm.mode
                    )

                    HStack(spacing: 8) {
                        Button(vm.allowRepeats ? "[RIPETIZIONI: ON]" : "[RIPETIZIONI: OFF]") {
                            Haptics.selection()
                            vm.allowRepeats.toggle()
                            vm.newGame()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: vm.allowRepeats ? .alt : .ink, minHeight: 38, fontSize: 10))

                        Button("NUOVO CODICE") {
                            Haptics.light()
                            vm.newGame()
                        }
                        .buttonStyle(BrutalistButtonStyle(variant: .accent, minHeight: 38, fontSize: 10))
                    }

                    if vm.won || vm.lost {
                        BrutalistStatusBox(
                            kind: vm.won ? .success : .error,
                            badge: vm.won ? "DECIFRATO" : "TENTATIVI ESAURITI",
                            title: vm.won ? "CODICE TROVATO IN \(vm.guesses.count) MOSSE!" : "CODICE SEGRETO:",
                            subtitle: vm.secret.map { vm.label(for: $0) }.joined(separator: "  ")
                        )
                    } else {
                        BrutalistStatusBox(
                            kind: .neutral,
                            badge: "DEDUZIONE",
                            title: "INDOVINA 4 POSIZIONI",
                            subtitle: "Pallino pieno = giusto posto. Pallino vuoto = simbolo presente, posto sbagliato."
                        )
                    }

                    // Draft row
                    HStack(spacing: 8) {
                        ForEach(0..<vm.codeLen, id: \.self) { i in
                            if i < vm.draft.count {
                                pegView(vm.draft[i], size: 42)
                            } else {
                                Rectangle()
                                    .fill(theme.palette.paperAlt.opacity(0.6))
                                    .frame(width: 42, height: 42)
                                    .overlay(Rectangle().strokeBorder(theme.palette.ink, style: StrokeStyle(lineWidth: 1.5, dash: [4, 2])))
                            }
                        }
                        Spacer()
                        Button("⌫") { vm.backspace() }
                            .buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 42, fontSize: 16))
                            .frame(width: 52)
                        Button("OK") { vm.submit() }
                            .buttonStyle(BrutalistButtonStyle(variant: .ink, minHeight: 42, fontSize: 12))
                            .frame(width: 64)
                            .disabled(vm.draft.count < vm.codeLen || vm.won || vm.lost)
                    }
                    .padding(10)
                    .brutalistBox(fill: theme.palette.surface, border: theme.palette.ink, lineWidth: 2)

                    // Keypad
                    HStack(spacing: 6) {
                        ForEach(0..<vm.alphabetSize, id: \.self) { s in
                            Button {
                                vm.addSymbol(s)
                            } label: {
                                pegView(s, size: 44)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                            .disabled(vm.won || vm.lost || (!vm.allowRepeats && vm.draft.contains(s)))
                            .opacity((!vm.allowRepeats && vm.draft.contains(s)) ? 0.3 : 1.0)
                        }
                    }
                    .padding(8)
                    .brutalistBox(fill: theme.palette.paperAlt, border: theme.palette.ink, lineWidth: 2)

                    // Guess history
                    VStack(spacing: 6) {
                        ForEach(Array(vm.guesses.enumerated().reversed()), id: \.element.id) { idx, g in
                            HStack(spacing: 8) {
                                Text("#\(idx + 1)")
                                    .font(BrutalistFont.mono(10, weight: .bold))
                                    .foregroundColor(theme.palette.muted)
                                    .frame(width: 26, alignment: .leading)
                                ForEach(0..<g.code.count, id: \.self) { i in
                                    pegView(g.code[i], size: 32)
                                }
                                Spacer()
                                feedbackPegs(blacks: g.blacks, whites: g.whites)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .brutalistBox(fill: theme.palette.surface, border: theme.palette.ink, lineWidth: 1.5)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .mastermind) }
        }
    }

    private func pegView(_ idx: Int, size: CGFloat) -> some View {
        let p = theme.palette
        let bg = vm.mode == .colors ? MastermindViewModel.symbolColor(idx) : p.ink
        let fg: Color = vm.mode == .colors ? .white : theme.onInkColor
        return ZStack {
            Rectangle().fill(bg)
            Text(vm.label(for: idx))
                .font(BrutalistFont.mono(size * 0.44, weight: .black))
                .foregroundColor(fg)
        }
        .frame(width: size, height: size)
        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))
    }

    private func feedbackPegs(blacks: Int, whites: Int) -> some View {
        let p = theme.palette
        return HStack(spacing: 4) {
            ForEach(0..<4, id: \.self) { i in
                if i < blacks {
                    Circle().fill(theme.accentColor).frame(width: 12, height: 12)
                        .overlay(Circle().strokeBorder(p.ink, lineWidth: 1.5))
                } else if i < blacks + whites {
                    Circle().fill(p.surface).frame(width: 12, height: 12)
                        .overlay(Circle().strokeBorder(p.ink, lineWidth: 2))
                } else {
                    Circle().fill(p.paperAlt).frame(width: 10, height: 10)
                }
            }
        }
    }
}
