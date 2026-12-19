import SwiftUI

struct HubView: View {
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @State private var selectedCategory: GameCategory = .all
    @State private var showSettings = false
    @State private var path: [PlayableGameID] = []

    private var filteredGames: [PlayableGameInfo] {
        if selectedCategory == .all {
            return GameRegistry.playable
        }
        return GameRegistry.playable.filter { $0.category == selectedCategory }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                BoredomBackdrop()

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        header
                        categoryBar

                        VStack(spacing: 11) {
                            ForEach(filteredGames) { game in
                                Button {
                                    Haptics.light()
                                    path.append(game.id)
                                } label: {
                                    GameCardView(info: game, wins: stats.winCount(for: game.id))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        footerOfflineBadge
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: PlayableGameID.self) { gameID in
                destinationView(for: gameID)
                    .toolbar(.hidden, for: .navigationBar)
            }
            .sheet(isPresented: $showSettings) {
                ThemeSettingsView()
                    .environmentObject(theme)
                    .environmentObject(stats)
            }
        }
    }

    private var header: some View {
        let p = theme.palette
        return VStack(spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                BoredomLogoMark(size: 36)

                HStack(spacing: 1) {
                    Text("boredom")
                        .font(BrutalistFont.display(25, weight: .black))
                        .tracking(-0.9)
                        .foregroundColor(p.ink)
                    Text("//")
                        .font(BrutalistFont.display(25, weight: .black))
                        .foregroundColor(theme.accentColor)
                }

                Spacer()

                Button {
                    Haptics.light()
                    showSettings = true
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(theme.accentColor)
                            .frame(width: 9, height: 9)
                            .overlay(Circle().strokeBorder(p.ink, lineWidth: 1))
                        Text("TEMI")
                            .font(BrutalistFont.mono(10, weight: .bold))
                            .foregroundColor(p.ink)
                    }
                    .padding(.horizontal, 9)
                    .frame(minHeight: 36)
                    .background(p.paperAlt.opacity(theme.glassLevel == .off ? 1.0 : 0.72))
                    .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)

            BrutalistStatStrip(items: [
                ("GIOCHI", "\(GameRegistry.playable.count)"),
                ("VITTORIE", "\(stats.totalWins)"),
                ("OFFLINE", "100%")
            ])
        }
    }

    private var categoryBar: some View {
        let p = theme.palette
        let glassOn = theme.glassLevel != .off
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(GameCategory.allCases) { cat in
                    let active = selectedCategory == cat
                    Button {
                        Haptics.selection()
                        selectedCategory = cat
                    } label: {
                        Text("[\(cat.rawValue)]")
                            .font(BrutalistFont.mono(11, weight: .bold))
                            .foregroundColor(active ? theme.onInkColor : p.ink)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 36)
                            .background {
                                if active {
                                    p.ink
                                } else if glassOn {
                                    ZStack {
                                        Rectangle().fill(.ultraThinMaterial)
                                        Rectangle().fill(p.surface.opacity(theme.surfaceTintOpacity))
                                    }
                                } else {
                                    p.surface
                                }
                            }
                            .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 1)
        }
    }

    private var footerOfflineBadge: some View {
        let p = theme.palette
        return HStack {
            Text("OFFLINE // \(GameRegistry.playable.count)/\(GameRegistry.playable.count) ATTIVI")
                .font(BrutalistFont.mono(10, weight: .bold))
                .foregroundColor(p.success)
            Spacer()
            Text("boredom// v1.1 · \(p.name)")
                .font(BrutalistFont.mono(10, weight: .bold))
                .foregroundColor(p.muted)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .brutalistBox(fill: p.paperAlt, border: p.ink, lineWidth: 1)
        .padding(.top, 4)
    }

    @ViewBuilder
    private func destinationView(for gameID: PlayableGameID) -> some View {
        switch gameID {
        case .parita: ParitaGameView()
        case .lightsOut: LightsOutGameView()
        case .sudoku: SudokuGameView()
        case .nonogram: NonogramGameView()
        case .game2048: Game2048GameView()
        case .sokoban: SokobanGameView()
        case .rushHour: RushHourGameView()
        case .flowFree: FlowFreeGameView()
        case .pipes: PipesGameView()
        case .mastermind: MastermindGameView()
        case .knights: KnightsKnavesGameView()
        case .minesweeper: MinesweeperGameView()
        case .futoshiki: FutoshikiGameView()
        case .kakuro: KakuroGameView()
        case .hashi: HashiGameView()
        case .circuits: CircuitsGameView()
        case .gameOfLife: GameOfLifeGameView()
        case .lightbot: LightbotGameView()
        case .chess: ChessGameView()
        }
    }
}

private struct GameCardView: View {
    @EnvironmentObject private var theme: ThemeStore
    let info: PlayableGameInfo
    let wins: Int

    var body: some View {
        let p = theme.palette
        HStack(alignment: .top, spacing: 12) {
            GameGlyphView(gameID: info.id)
                .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(info.code)
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .foregroundColor(theme.onAccentColor)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(theme.accentColor)
                    Text(info.category.rawValue)
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .foregroundColor(p.muted)
                    Spacer()
                    if wins > 0 {
                        Text("V: \(wins)")
                            .font(BrutalistFont.mono(10, weight: .bold))
                            .foregroundColor(p.success)
                    }
                }

                Text(info.title)
                    .font(BrutalistFont.display(17, weight: .black))
                    .tracking(-0.3)
                    .foregroundColor(p.ink)

                Text(info.subtitle)
                    .font(BrutalistFont.mono(11, weight: .regular))
                    .foregroundColor(p.ink.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 5) {
                    ForEach(info.tags, id: \.self) { tag in
                        Text(tag)
                            .font(BrutalistFont.mono(9, weight: .bold))
                            .foregroundColor(p.ink)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(p.paperAlt.opacity(theme.glassLevel == .off ? 1.0 : 0.72))
                            .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 1))
                    }
                    Spacer()
                    Text("→")
                        .font(BrutalistFont.mono(13, weight: .black))
                        .foregroundColor(theme.accentColor)
                }
                .padding(.top, 2)
            }
        }
        .padding(11)
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
        .brutalistCardShadow(color: p.ink, offset: 3)
    }
}

private struct GameGlyphView: View {
    @EnvironmentObject private var theme: ThemeStore
    let gameID: PlayableGameID

    var body: some View {
        let p = theme.palette
        let accent = theme.accentColor
        let baseDark = p.isDark ? p.paperAlt : p.ink
        let lightTile = p.isDark ? p.ink : p.paper

        ZStack {
            Rectangle().fill(baseDark)
            switch gameID {
            case .parita:
                HStack(spacing: 3) {
                    Circle().fill(lightTile).frame(width: 18, height: 18)
                    Rectangle().fill(accent).frame(width: 12, height: 24)
                }
            case .lightsOut:
                VStack(spacing: 2) {
                    HStack(spacing: 2) { cell(true, accent, lightTile); cell(false, accent, lightTile); cell(true, accent, lightTile) }
                    HStack(spacing: 2) { cell(false, accent, lightTile); cell(true, accent, lightTile); cell(false, accent, lightTile) }
                    HStack(spacing: 2) { cell(true, accent, lightTile); cell(false, accent, lightTile); cell(false, accent, lightTile) }
                }
            case .sudoku:
                Text("9")
                    .font(BrutalistFont.mono(22, weight: .black))
                    .foregroundColor(lightTile)
                    .overlay(Rectangle().strokeBorder(accent, lineWidth: 2).frame(width: 34, height: 34))
            case .nonogram:
                VStack(spacing: 2) {
                    HStack(spacing: 2) { cell(false, lightTile, lightTile); cell(true, accent, lightTile); cell(false, lightTile, lightTile) }
                    HStack(spacing: 2) { cell(true, lightTile, lightTile); cell(true, lightTile, lightTile); cell(true, lightTile, lightTile) }
                    HStack(spacing: 2) { cell(false, lightTile, lightTile); cell(true, lightTile, lightTile); cell(false, lightTile, lightTile) }
                }
            case .game2048:
                Text("20\n48")
                    .font(BrutalistFont.mono(13, weight: .black))
                    .foregroundColor(lightTile)
                    .multilineTextAlignment(.center)
                    .overlay(Rectangle().fill(accent).frame(width: 10, height: 4).offset(x: 10, y: 12))
            case .sokoban:
                ZStack {
                    Rectangle().stroke(lightTile, lineWidth: 2).frame(width: 32, height: 32)
                    Rectangle().fill(accent).frame(width: 14, height: 14).offset(x: -5, y: 5)
                    Circle().fill(lightTile).frame(width: 10, height: 10).offset(x: 7, y: -7)
                }
            case .rushHour:
                VStack(alignment: .leading, spacing: 3) {
                    Rectangle().fill(lightTile.opacity(0.6)).frame(width: 26, height: 8)
                    HStack(spacing: 2) {
                        Rectangle().fill(accent).frame(width: 24, height: 10)
                        Rectangle().fill(lightTile).frame(width: 6, height: 10)
                    }
                    Rectangle().fill(lightTile).frame(width: 10, height: 8).padding(.leading, 20)
                }
            case .flowFree:
                ZStack {
                    Path { path in
                        path.move(to: CGPoint(x: 10, y: 12))
                        path.addLine(to: CGPoint(x: 34, y: 12))
                        path.addLine(to: CGPoint(x: 34, y: 38))
                    }.stroke(accent, lineWidth: 5)
                    Circle().fill(lightTile).frame(width: 10, height: 10).position(x: 14, y: 36)
                    Circle().fill(accent).frame(width: 10, height: 10).position(x: 34, y: 38)
                }
            case .pipes:
                ZStack {
                    Rectangle().fill(accent).frame(width: 8, height: 36)
                    Rectangle().fill(lightTile).frame(width: 36, height: 8)
                    Circle().fill(lightTile).frame(width: 12, height: 12).overlay(Circle().strokeBorder(accent, lineWidth: 2))
                }
            case .mastermind:
                HStack(spacing: 3) {
                    Circle().fill(accent).frame(width: 10, height: 10)
                    Circle().fill(lightTile).frame(width: 10, height: 10)
                    Circle().strokeBorder(accent, lineWidth: 2).frame(width: 10, height: 10)
                }
            case .knights:
                Text("SAT")
                    .font(BrutalistFont.mono(13, weight: .black))
                    .foregroundColor(lightTile)
                    .padding(4)
                    .overlay(Rectangle().strokeBorder(accent, lineWidth: 2))
            case .minesweeper:
                ZStack {
                    Rectangle().stroke(lightTile, lineWidth: 2).frame(width: 32, height: 32)
                    Circle().fill(accent).frame(width: 14, height: 14)
                    Rectangle().fill(lightTile).frame(width: 22, height: 2.5)
                    Rectangle().fill(lightTile).frame(width: 2.5, height: 22)
                }
            case .futoshiki:
                Text("1<4")
                    .font(BrutalistFont.mono(13, weight: .black))
                    .foregroundColor(accent)
            case .kakuro:
                ZStack {
                    Rectangle().stroke(lightTile, lineWidth: 2).frame(width: 32, height: 32)
                    Path { path in path.move(to: CGPoint(x: 10, y: 10)); path.addLine(to: CGPoint(x: 42, y: 42)) }
                        .stroke(accent, lineWidth: 2)
                }
            case .hashi:
                ZStack {
                    Rectangle().fill(accent).frame(width: 26, height: 4)
                    Circle().fill(lightTile).frame(width: 12, height: 12).offset(x: -13)
                    Circle().fill(lightTile).frame(width: 12, height: 12).offset(x: 13)
                }
            case .circuits:
                Text("&|!")
                    .font(BrutalistFont.mono(15, weight: .black))
                    .foregroundColor(accent)
            case .gameOfLife:
                VStack(spacing: 2) {
                    HStack(spacing: 2) { cell(false, lightTile, lightTile); cell(true, accent, lightTile); cell(false, lightTile, lightTile) }
                    HStack(spacing: 2) { cell(false, lightTile, lightTile); cell(true, accent, lightTile); cell(false, lightTile, lightTile) }
                    HStack(spacing: 2) { cell(false, lightTile, lightTile); cell(true, accent, lightTile); cell(false, lightTile, lightTile) }
                }
            case .lightbot:
                Text("▶P1")
                    .font(BrutalistFont.mono(13, weight: .black))
                    .foregroundColor(lightTile)
                    .padding(3)
                    .background(accent.opacity(0.35))
            case .chess:
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        Rectangle().fill(p.boardLight).frame(width: 16, height: 16)
                        Rectangle().fill(accent).frame(width: 16, height: 16)
                    }
                    HStack(spacing: 0) {
                        Rectangle().fill(p.boardDark).frame(width: 16, height: 16)
                        Rectangle().fill(p.boardLight).frame(width: 16, height: 16)
                    }
                }
                .overlay(Text("♞").font(.system(size: 24)).foregroundColor(Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)))
            }
        }
        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))
    }

    private func cell(_ on: Bool, _ onColor: Color, _ lightTile: Color) -> some View {
        Rectangle()
            .fill(on ? onColor : lightTile.opacity(0.24))
            .frame(width: 10, height: 10)
    }
}
