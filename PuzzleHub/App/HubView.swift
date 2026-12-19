import SwiftUI

struct HubView: View {
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var theme: ThemeStore
    @State private var selectedCategory: GameCategory = .all
    @State private var showRoadmap = false
    @State private var showSettings = false
    @State private var path: [PlayableGameID] = []

    private var filteredGames: [PlayableGameInfo] {
        if selectedCategory == .all {
            return GameRegistry.playable
        }
        return GameRegistry.playable.filter { $0.category == selectedCategory }
    }

    private var filteredRoadmap: [RoadmapGame] {
        if selectedCategory == .all {
            return GameRegistry.roadmap
        }
        return GameRegistry.roadmap.filter { $0.category == selectedCategory }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                BoredomBackdrop()

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        header
                        categoryBar

                        if filteredGames.isEmpty {
                            BrutalistStatusBox(
                                kind: .warning,
                                badge: "SEZIONE // \(selectedCategory.rawValue)",
                                title: "IN ARRIVO IN QUESTA CATEGORIA",
                                subtitle: "Apri la lista [IN ARRIVO] qui sotto per vedere i titoli previsti."
                            )
                        } else {
                            VStack(spacing: 12) {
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
                        }

                        roadmapSection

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
                ("ROADMAP", "\(GameRegistry.roadmap.count)")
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

    private var roadmapSection: some View {
        let p = theme.palette
        return VStack(alignment: .leading, spacing: 8) {
            Button {
                Haptics.selection()
                if theme.minimalMotion {
                    showRoadmap.toggle()
                } else {
                    withAnimation(.easeOut(duration: 0.12)) {
                        showRoadmap.toggle()
                    }
                }
            } label: {
                HStack {
                    Text(showRoadmap ? "▼ IN ARRIVO (\(filteredRoadmap.count))" : "▶ IN ARRIVO (\(filteredRoadmap.count))")
                        .font(BrutalistFont.mono(11, weight: .bold))
                        .foregroundColor(p.ink)
                    Spacer()
                    Text(showRoadmap ? "CHIUDI" : "MOSTRA")
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .foregroundColor(p.muted)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 42)
                .brutalistBox(fill: p.paperAlt, border: p.ink, lineWidth: 1.5)
            }
            .buttonStyle(.plain)

            if showRoadmap || filteredGames.isEmpty {
                VStack(spacing: 6) {
                    ForEach(filteredRoadmap) { item in
                        HStack(alignment: .top, spacing: 10) {
                            Text(String(item.category.rawValue.prefix(3)))
                                .font(BrutalistFont.mono(9, weight: .bold))
                                .foregroundColor(theme.onInkColor)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 3)
                                .background(p.muted)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(BrutalistFont.mono(12, weight: .bold))
                                    .foregroundColor(p.ink)
                                Text(item.detail)
                                    .font(BrutalistFont.mono(10, weight: .regular))
                                    .foregroundColor(p.muted)
                            }
                            Spacer()
                            Text("PRESTO")
                                .font(BrutalistFont.mono(9, weight: .bold))
                                .foregroundColor(p.muted)
                        }
                        .padding(10)
                        .brutalistBox(fill: p.surface.opacity(0.9), border: p.muted, lineWidth: 1)
                    }
                }
            }
        }
        .padding(.top, 4)
    }

    private var footerOfflineBadge: some View {
        let p = theme.palette
        return HStack {
            Text("OFFLINE // LOCALE")
                .font(BrutalistFont.mono(10, weight: .bold))
                .foregroundColor(p.success)
            Spacer()
            Text("boredom// v1.0 · \(p.name)")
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
        case .parita:
            ParitaGameView()
        case .lightsOut:
            LightsOutGameView()
        case .rushHour:
            RushHourGameView()
        case .minesweeper:
            MinesweeperGameView()
        case .chess:
            ChessGameView()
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
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 5) {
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
                    .font(BrutalistFont.display(18, weight: .black))
                    .tracking(-0.4)
                    .foregroundColor(p.ink)

                Text(info.subtitle)
                    .font(BrutalistFont.mono(11, weight: .regular))
                    .foregroundColor(p.ink.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 6) {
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
                    Text("GIOCA →")
                        .font(BrutalistFont.mono(11, weight: .bold))
                        .foregroundColor(theme.accentColor)
                }
                .padding(.top, 2)
            }
        }
        .padding(12)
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
                HStack(spacing: 4) {
                    Circle().fill(lightTile).frame(width: 20, height: 20)
                    Rectangle().fill(accent).frame(width: 14, height: 26)
                }
            case .lightsOut:
                VStack(spacing: 3) {
                    HStack(spacing: 3) {
                        glyphCell(true, accent: accent, lightTile: lightTile)
                        glyphCell(false, accent: accent, lightTile: lightTile)
                        glyphCell(true, accent: accent, lightTile: lightTile)
                    }
                    HStack(spacing: 3) {
                        glyphCell(false, accent: accent, lightTile: lightTile)
                        glyphCell(true, accent: accent, lightTile: lightTile)
                        glyphCell(false, accent: accent, lightTile: lightTile)
                    }
                    HStack(spacing: 3) {
                        glyphCell(true, accent: accent, lightTile: lightTile)
                        glyphCell(false, accent: accent, lightTile: lightTile)
                        glyphCell(false, accent: accent, lightTile: lightTile)
                    }
                }
            case .rushHour:
                VStack(alignment: .leading, spacing: 4) {
                    Rectangle().fill(lightTile.opacity(0.65)).frame(width: 30, height: 10)
                    HStack(spacing: 3) {
                        Rectangle().fill(accent).frame(width: 28, height: 11)
                        Rectangle().fill(lightTile).frame(width: 8, height: 11)
                    }
                    Rectangle().fill(lightTile).frame(width: 11, height: 10).padding(.leading, 22)
                }
            case .minesweeper:
                ZStack {
                    Rectangle().stroke(lightTile, lineWidth: 2).frame(width: 34, height: 34)
                    Circle().fill(accent).frame(width: 16, height: 16)
                    Rectangle().fill(lightTile).frame(width: 24, height: 2.5)
                    Rectangle().fill(lightTile).frame(width: 2.5, height: 24)
                }
            case .chess:
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        Rectangle().fill(p.boardLight).frame(width: 18, height: 18)
                        Rectangle().fill(accent).frame(width: 18, height: 18)
                    }
                    HStack(spacing: 0) {
                        Rectangle().fill(p.boardDark).frame(width: 18, height: 18)
                        Rectangle().fill(p.boardLight).frame(width: 18, height: 18)
                    }
                }
                .overlay(Text("♞").font(.system(size: 26)).foregroundColor(Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)))
            }
        }
        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))
    }

    private func glyphCell(_ on: Bool, accent: Color, lightTile: Color) -> some View {
        Rectangle()
            .fill(on ? accent : lightTile.opacity(0.28))
            .frame(width: 11, height: 11)
    }
}
