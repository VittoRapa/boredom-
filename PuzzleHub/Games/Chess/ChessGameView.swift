import SwiftUI
import Combine

final class ChessViewModel: ObservableObject {
    @Published var variant: ChessVariant = .classic
    @Published var mode: ChessMode = .vsCPU
    @Published var difficulty: ChessDifficulty = .medium
    @Published var humanPlaysWhite: Bool = true
    @Published var tutorLive: Bool = true

    @Published var position: ChessPosition = ChessPosition.initial(variant: .classic)
    @Published var history: [ChessPosition] = []
    @Published var moveLog: [String] = []
    @Published var repetitionCounts: [String: Int] = [:]
    @Published var lastMove: ChessMove? = nil

    @Published var selectedSquare: Int? = nil
    @Published var legalTargets: [ChessMove] = []
    @Published var pendingPromotionMoves: [ChessMove] = []
    @Published var showPromotionPicker: Bool = false

    @Published var outcome: ChessGameOutcome = .ongoing
    @Published var isThinking: Bool = false
    @Published var activeAdvice: TutorAdvice? = nil

    @Published var tutorKind: StatusKind = .info
    @Published var tutorBadge: String = "TUTOR // PRONTO"
    @Published var tutorTitle: String = "TOCCA [CONSIGLIA] PER IMPARARE"
    @Published var tutorSub: String = "Ogni mossa consigliata spiega tattica, scacchi, forchette, centro e regole della variante."

    private var searchToken: Int = 0
    var onWin: (() -> Void)?

    init() {
        newGame()
    }

    var isBoardFlipped: Bool {
        mode == .vsCPU && !humanPlaysWhite
    }

    var isHumanTurn: Bool {
        if outcome != .ongoing { return false }
        if mode == .passAndPlay { return true }
        return position.sideToMove == (humanPlaysWhite ? .white : .black)
    }

    func setVariant(_ next: ChessVariant) {
        guard variant != next else { return }
        variant = next
        newGame()
    }

    func setMode(_ next: ChessMode) {
        guard mode != next else { return }
        mode = next
        newGame()
    }

    func setHumanColor(white: Bool) {
        guard humanPlaysWhite != white else { return }
        humanPlaysWhite = white
        newGame()
    }

    func newGame() {
        searchToken += 1
        position = ChessPosition.initial(variant: variant)
        history = []
        moveLog = []
        lastMove = nil
        selectedSquare = nil
        legalTargets = []
        pendingPromotionMoves = []
        showPromotionPicker = false
        outcome = .ongoing
        isThinking = false
        activeAdvice = nil
        repetitionCounts = [position.positionKey(): 1]
        tutorKind = .info
        tutorBadge = "TUTOR // \(variant.rawValue)"
        tutorTitle = "PARTITA INIZIATA"
        tutorSub = variant.shortRule
        maybeTriggerCPU()
    }

    func undo() {
        guard !history.isEmpty else { return }
        searchToken += 1
        isThinking = false
        activeAdvice = nil
        selectedSquare = nil
        legalTargets = []
        showPromotionPicker = false

        var stepsToPop = 1
        if mode == .vsCPU && history.count >= 2 && isHumanTurn {
            stepsToPop = 2
        }
        for _ in 0..<stepsToPop {
            guard let prev = history.popLast() else { break }
            let curKey = position.positionKey()
            if let cnt = repetitionCounts[curKey], cnt > 1 {
                repetitionCounts[curKey] = cnt - 1
            } else {
                repetitionCounts.removeValue(forKey: curKey)
            }
            position = prev
            _ = moveLog.popLast()
        }
        lastMove = nil
        outcome = position.outcome(repetitionCounts: repetitionCounts)
        tutorKind = .neutral
        tutorBadge = "TUTOR // ANNULLA"
        tutorTitle = "MOSSA ANNULLATA"
        tutorSub = "Tocca al \(position.sideToMove.nameIT)."
        Haptics.light()
    }

    func tapSquare(_ sq: Int) {
        guard isHumanTurn, !isThinking, !showPromotionPicker else { return }

        // If tapping a legal destination of the currently selected piece
        let matching = legalTargets.filter { $0.to == sq }
        if !matching.isEmpty {
            if matching.count > 1 && matching.first?.promotion != nil {
                pendingPromotionMoves = matching
                showPromotionPicker = true
                return
            }
            executeMove(matching[0], isHuman: true)
            return
        }

        // Otherwise select own piece
        if let piece = position.board[sq], piece.color == position.sideToMove {
            let allLegal = position.legalMoves()
            let targets = allLegal.filter { $0.from == sq }
            selectedSquare = sq
            legalTargets = targets
            Haptics.selection()
        } else {
            selectedSquare = nil
            legalTargets = []
        }
    }

    func pickPromotion(_ kind: PieceKind) {
        defer {
            showPromotionPicker = false
            pendingPromotionMoves = []
        }
        if let move = pendingPromotionMoves.first(where: { $0.promotion == kind }) {
            executeMove(move, isHuman: true)
        }
    }

    func cancelPromotion() {
        showPromotionPicker = false
        pendingPromotionMoves = []
    }

    private func executeMove(_ move: ChessMove, isHuman: Bool) {
        let before = position
        let notation = before.moveNotation(move)
        let shouldAnalyzeHuman = isHuman && tutorLive

        history.append(before)
        position = before.apply(move)
        moveLog.append(notation)
        lastMove = move
        selectedSquare = nil
        legalTargets = []
        activeAdvice = nil

        let key = position.positionKey()
        repetitionCounts[key, default: 0] += 1
        outcome = position.outcome(repetitionCounts: repetitionCounts)

        if before.board[move.to] != nil || move.isEnPassant {
            Haptics.medium()
        } else {
            Haptics.light()
        }

        switch outcome {
        case .win(let winner, let reason):
            Haptics.success()
            if mode == .passAndPlay || winner == (humanPlaysWhite ? .white : .black) {
                onWin?()
            }
            tutorKind = .success
            tutorBadge = "FINE PARTITA"
            tutorTitle = "\(winner.nameIT.uppercased()) VINCE!"
            tutorSub = reason
            return
        case .draw(let reason):
            tutorKind = .warning
            tutorBadge = "FINE PARTITA"
            tutorTitle = "PATTA"
            tutorSub = reason
            return
        case .ongoing:
            if position.isInCheck(position.sideToMove) {
                Haptics.error()
            }
        }

        if shouldAnalyzeHuman {
            let token = searchToken
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let feedback = ChessTutor.evaluatePlayedMove(before: before, played: move)
                DispatchQueue.main.async {
                    guard let self = self, self.searchToken == token, let fb = feedback else { return }
                    self.tutorKind = fb.kind
                    self.tutorBadge = fb.badge
                    self.tutorTitle = fb.title
                    self.tutorSub = fb.sub
                }
            }
        } else if !isHuman {
            let reasons = ChessTutor.explain(move: move, in: before)
            tutorKind = .neutral
            tutorBadge = "CPU // \(notation)"
            tutorTitle = "AVVERSARIO GIOCA \(notation)"
            tutorSub = reasons.first ?? ""
        }

        maybeTriggerCPU()
    }

    private func maybeTriggerCPU() {
        guard mode == .vsCPU, outcome == .ongoing else { return }
        let cpuColor: ChessColor = humanPlaysWhite ? .black : .white
        guard position.sideToMove == cpuColor else { return }

        isThinking = true
        searchToken += 1
        let token = searchToken
        let snapshot = position
        let diff = difficulty

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let move = ChessAI.bestMove(for: snapshot, difficulty: diff)
            DispatchQueue.main.async {
                guard let self = self, self.searchToken == token else { return }
                self.isThinking = false
                if let move = move {
                    self.executeMove(move, isHuman: false)
                }
            }
        }
    }

    func requestAdvice() {
        guard outcome == .ongoing, !isThinking else { return }
        isThinking = true
        let token = searchToken
        let snapshot = position
        tutorKind = .info
        tutorBadge = "TUTOR // ANALISI"
        tutorTitle = "CALCOLO MOSSA MIGLIORE..."
        tutorSub = "Valutazione tattica e strategica della posizione."

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let advice = ChessTutor.advise(for: snapshot)
            DispatchQueue.main.async {
                guard let self = self, self.searchToken == token else { return }
                self.isThinking = false
                guard let advice = advice else { return }
                self.activeAdvice = advice
                self.tutorKind = .info
                self.tutorBadge = advice.badge
                self.tutorTitle = advice.title
                self.tutorSub = advice.reasons.joined(separator: " ")
                Haptics.selection()
            }
        }
    }

    func playSuggestedMove() {
        guard let advice = activeAdvice, isHumanTurn, !isThinking else { return }
        executeMove(advice.move, isHuman: false)
        if outcome == .ongoing {
            tutorKind = .success
            tutorBadge = "TUTOR // APPLICATA"
            tutorTitle = "GIOCATA \(advice.notation)"
            tutorSub = advice.reasons.first ?? ""
        }
    }
}

struct ChessGameView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @StateObject private var vm = ChessViewModel()
    @State private var boardWidth: CGFloat = 335

    var body: some View {
        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(spacing: 10) {
                    GameTopBar(title: "SCACCHI", trailingBadge: vm.variant.rawValue) {
                        dismiss()
                    }

                    variantStrip
                    modeControls
                    statusStrip

                    boardContainer

                    tutorBox

                    actionButtons

                    if !vm.moveLog.isEmpty {
                        moveLogStrip
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }

            if vm.showPromotionPicker {
                promotionOverlay
            }
        }
        .onAppear {
            vm.onWin = { stats.recordWin(for: .chess) }
        }
    }

    private var variantStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(ChessVariant.allCases) { v in
                    let active = vm.variant == v
                    Button {
                        Haptics.selection()
                        vm.setVariant(v)
                    } label: {
                        Text("[\(v.rawValue)]")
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
    }

    private var modeControls: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                BrutalistSegmented(
                    options: ChessMode.allCases.map { ($0, "[\($0.rawValue)]") },
                    selection: Binding(get: { vm.mode }, set: { vm.setMode($0) }),
                    height: 38
                )

                if vm.mode == .vsCPU {
                    BrutalistSegmented(
                        options: [(true, "♔ B"), (false, "♚ N")],
                        selection: Binding(get: { vm.humanPlaysWhite }, set: { vm.setHumanColor(white: $0) }),
                        height: 38
                    )
                    .frame(width: 112)
                }
            }

            if vm.mode == .vsCPU {
                BrutalistSegmented(
                    options: ChessDifficulty.allCases.map { ($0, $0.rawValue) },
                    selection: $vm.difficulty,
                    height: 34,
                    fontSize: 10
                )
            }
        }
    }

    private var statusStrip: some View {
        Group {
            if vm.variant == .threeCheck {
                BrutalistStatStrip(items: [
                    ("TURNO", vm.position.sideToMove == .white ? "BIANCO" : "NERO"),
                    ("SCACCHI B", "\(vm.position.checksGivenByWhite)/3"),
                    ("SCACCHI N", "\(vm.position.checksGivenByBlack)/3")
                ])
            } else {
                BrutalistStatStrip(items: [
                    ("TURNO", vm.isThinking ? "..." : (vm.position.sideToMove == .white ? "BIANCO" : "NERO")),
                    ("MOSSA", "\(vm.position.fullMoveNumber)"),
                    ("STATO", vm.position.isInCheck(vm.position.sideToMove) ? "SCACCO!" : "OK")
                ])
            }
        }
    }

    private var boardContainer: some View {
        let cell = max(32, floor((boardWidth - 18) / 8.0))
        let side = cell * 8
        let flipped = vm.isBoardFlipped

        return VStack(spacing: 0) {
            ForEach(0..<8, id: \.self) { displayRow in
                let r = flipped ? 7 - displayRow : displayRow
                HStack(spacing: 0) {
                    Text("\(8 - r)")
                        .font(BrutalistFont.mono(9, weight: .bold))
                        .foregroundColor(BrutalistColor.muted)
                        .frame(width: 16, height: cell)

                    ForEach(0..<8, id: \.self) { displayCol in
                        let c = flipped ? 7 - displayCol : displayCol
                        let sq = r * 8 + c
                        squareView(sq: sq, r: r, c: c, size: cell)
                    }
                }
            }

            HStack(spacing: 0) {
                Color.clear.frame(width: 16, height: 16)
                let files = ["a", "b", "c", "d", "e", "f", "g", "h"]
                ForEach(0..<8, id: \.self) { displayCol in
                    let c = flipped ? 7 - displayCol : displayCol
                    Text(files[c])
                        .font(BrutalistFont.mono(9, weight: .bold))
                        .foregroundColor(BrutalistColor.muted)
                        .frame(width: cell, height: 16)
                }
            }
        }
        .frame(width: side + 16)
        .frame(maxWidth: .infinity)
        .readWidth { w in
            if abs(w - boardWidth) > 0.5 { boardWidth = w }
        }
        .padding(8)
        .brutalistBox(fill: BrutalistColor.surface, border: BrutalistColor.ink, lineWidth: 2)
    }

    @ViewBuilder
    private func squareView(sq: Int, r: Int, c: Int, size: CGFloat) -> some View {
        let isLight = (r + c) % 2 == 0
        let piece = vm.position.board[sq]
        let isSelected = vm.selectedSquare == sq
        let targetMove = vm.legalTargets.first(where: { $0.to == sq })
        let isLast = vm.lastMove?.from == sq || vm.lastMove?.to == sq
        let isAdviceFrom = vm.activeAdvice?.move.from == sq
        let isAdviceTo = vm.activeAdvice?.move.to == sq
        let isHill = vm.variant == .kingOfTheHill && ChessPosition.isCenter(sq)
        let isCheckedKing = piece.map { $0.kind == .king && vm.position.isInCheck($0.color) } ?? false

        let bg: Color = {
            if isCheckedKing { return BrutalistColor.accent.opacity(0.75) }
            if isSelected { return BrutalistColor.boardSelect }
            if isAdviceTo { return BrutalistColor.infoBlueSoft }
            if isAdviceFrom { return BrutalistColor.infoBlue.opacity(0.28) }
            if isLast { return BrutalistColor.boardSelect.opacity(0.55) }
            return isLight ? BrutalistColor.boardLight : BrutalistColor.boardDark
        }()

        ZStack {
            bg

            if isHill {
                Rectangle()
                    .strokeBorder(BrutalistColor.accent.opacity(0.65), style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
                    .padding(2)
            }

            if let piece = piece {
                let pieceInk = Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)
                Text(piece.kind.symbol(for: .black))
                    .font(.system(size: size * 0.72))
                    .foregroundColor(piece.color == .white ? Color.white : pieceInk)
                    .shadow(
                        color: piece.color == .white ? pieceInk : .clear,
                        radius: 0, x: 0, y: 1
                    )
                    .shadow(
                        color: piece.color == .white ? pieceInk : .clear,
                        radius: 0, x: 1, y: 0
                    )
                    .shadow(
                        color: piece.color == .white ? pieceInk : .clear,
                        radius: 0, x: -1, y: 0
                    )
                    .shadow(
                        color: piece.color == .white ? pieceInk : .clear,
                        radius: 0, x: 0, y: -1
                    )
            }

            if targetMove != nil {
                if piece != nil {
                    Circle()
                        .strokeBorder(BrutalistColor.accent, lineWidth: 3)
                        .frame(width: size * 0.86, height: size * 0.86)
                } else {
                    Circle()
                        .fill(Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255).opacity(0.34))
                        .frame(width: size * 0.3, height: size * 0.3)
                }
            }
        }
        .frame(width: size, height: size)
        .overlay {
            if isAdviceFrom || isAdviceTo {
                Rectangle().strokeBorder(BrutalistColor.infoBlue, lineWidth: 3)
            } else {
                Rectangle().strokeBorder(BrutalistColor.ink.opacity(0.18), lineWidth: 0.5)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            vm.tapSquare(sq)
        }
    }

    private var tutorBox: some View {
        VStack(spacing: 6) {
            BrutalistStatusBox(
                kind: vm.tutorKind,
                badge: vm.tutorBadge,
                title: vm.tutorTitle,
                subtitle: vm.tutorSub
            )

            if let advice = vm.activeAdvice, vm.isHumanTurn {
                Button("APPLICA CONSIGLIO: \(advice.notation)") {
                    vm.playSuggestedMove()
                }
                .buttonStyle(BrutalistButtonStyle(variant: .success, minHeight: 40, fontSize: 11))
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button("ANNULLA") { vm.undo() }
                    .buttonStyle(BrutalistButtonStyle(variant: .surface))
                    .disabled(vm.history.isEmpty || vm.isThinking)

                Button("CONSIGLIA") { vm.requestAdvice() }
                    .buttonStyle(BrutalistButtonStyle(variant: .ink))
                    .disabled(vm.outcome != .ongoing || vm.isThinking || !vm.isHumanTurn)

                Button("NUOVA") {
                    Haptics.light()
                    vm.newGame()
                }
                .buttonStyle(BrutalistButtonStyle(variant: .accent))
            }

            Button(vm.tutorLive ? "[TUTOR LIVE: ON]" : "[TUTOR LIVE: OFF]") {
                Haptics.selection()
                vm.tutorLive.toggle()
            }
            .buttonStyle(BrutalistButtonStyle(variant: vm.tutorLive ? .ink : .alt, minHeight: 38, fontSize: 11))
        }
    }

    private var moveLogStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(0..<((vm.moveLog.count + 1) / 2), id: \.self) { pairIdx in
                    let w = vm.moveLog[pairIdx * 2]
                    let b = pairIdx * 2 + 1 < vm.moveLog.count ? vm.moveLog[pairIdx * 2 + 1] : ""
                    Text("\(pairIdx + 1). \(w) \(b)")
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .foregroundColor(BrutalistColor.ink)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .brutalistBox(fill: BrutalistColor.paperAlt, border: BrutalistColor.ink, lineWidth: 1.5)
    }

    private var promotionOverlay: some View {
        ZStack {
            BrutalistColor.ink.opacity(0.65).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("PROMOZIONE PEDONE")
                    .font(BrutalistFont.display(18, weight: .black))
                    .foregroundColor(BrutalistColor.ink)

                HStack(spacing: 8) {
                    ForEach([PieceKind.queen, .rook, .bishop, .knight], id: \.self) { kind in
                        Button {
                            vm.pickPromotion(kind)
                        } label: {
                            VStack(spacing: 4) {
                                Text(kind.symbol(for: vm.position.sideToMove))
                                    .font(.system(size: 34))
                                Text(kind.nameIT)
                                    .font(BrutalistFont.mono(9, weight: .bold))
                            }
                            .foregroundColor(BrutalistColor.ink)
                            .frame(maxWidth: .infinity, minHeight: 68)
                            .brutalistBox(fill: BrutalistColor.paperAlt, border: BrutalistColor.ink, lineWidth: 2)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button("ANNULLA") {
                    vm.cancelPromotion()
                }
                .buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 40, fontSize: 11))
            }
            .padding(16)
            .brutalistBox(fill: BrutalistColor.surface, border: BrutalistColor.ink, lineWidth: 2)
            .padding(.horizontal, 20)
        }
    }
}
