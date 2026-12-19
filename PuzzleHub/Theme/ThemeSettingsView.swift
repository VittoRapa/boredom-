import SwiftUI

struct ThemeSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var theme: ThemeStore
    @EnvironmentObject private var stats: StatsStore

    var body: some View {
        let p = theme.palette

        ZStack {
            BoredomBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header

                    previewCard

                    // 6 base palettes
                    VStack(alignment: .leading, spacing: 8) {
                        sectionLabel("PALETTE BASE (CHIARE E SCURE)")

                        LazyVGrid(
                            columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                            spacing: 8
                        ) {
                            ForEach(ThemePalette.all) { pal in
                                paletteTile(pal)
                            }
                        }
                    }

                    // 8 accent colors
                    VStack(alignment: .leading, spacing: 8) {
                        sectionLabel("COLORE ACCENTO")

                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4),
                            spacing: 8
                        ) {
                            ForEach(AccentPresetID.allCases) { preset in
                                accentTile(preset)
                            }
                        }
                    }

                    // Liquid Glass intensity
                    VStack(alignment: .leading, spacing: 8) {
                        sectionLabel("LIQUID GLASS")

                        BrutalistSegmented(
                            options: GlassIntensity.allCases.map { ($0, "[\($0.rawValue)]") },
                            selection: $theme.glassLevel,
                            height: 42
                        )
                    }

                    // Motion preference
                    VStack(alignment: .leading, spacing: 8) {
                        sectionLabel("FLUIDITA / ANIMAZIONI")

                        BrutalistSegmented(
                            options: [(true, "[OFF / ISTANTANEE]"), (false, "[MINIME]")],
                            selection: $theme.minimalMotion,
                            height: 42,
                            fontSize: 10
                        )
                    }

                    // Offline status
                    BrutalistStatusBox(
                        kind: .success,
                        badge: "STATO // 100% OFFLINE",
                        title: "NESSUNA CONNESSIONE RICHIESTA",
                        subtitle: "Giochi, solver, scacchi AI, tutor e temi girano interamente sul dispositivo e si salvano in locale."
                    )

                    Button("CHIUDI") {
                        Haptics.light()
                        dismiss()
                    }
                    .buttonStyle(BrutalistButtonStyle(variant: .ink))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
            }
        }
        .preferredColorScheme(p.isDark ? .dark : .light)
    }

    private var header: some View {
        let p = theme.palette
        return HStack(spacing: 10) {
            BoredomLogoMark(size: 32)
            HStack(spacing: 3) {
                Text("TEMI")
                    .font(BrutalistFont.display(20, weight: .black))
                    .foregroundColor(p.ink)
                Text("//")
                    .font(BrutalistFont.display(20, weight: .black))
                    .foregroundColor(theme.accentColor)
            }
            Spacer()
            Button("FATTO") {
                Haptics.light()
                dismiss()
            }
            .buttonStyle(BrutalistButtonStyle(variant: .surface, minHeight: 36, fontSize: 10))
            .frame(width: 78)
        }
        .padding(10)
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
    }

    private var previewCard: some View {
        let p = theme.palette
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("ANTEPRIMA")
                    .font(BrutalistFont.mono(10, weight: .bold))
                    .foregroundColor(p.muted)
                Spacer()
                Text("\(p.name) · \(theme.accentID.label)")
                    .font(BrutalistFont.mono(10, weight: .bold))
                    .foregroundColor(theme.accentColor)
            }
            HStack(spacing: 8) {
                BoredomLogoMark(size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("boredom//")
                        .font(BrutalistFont.display(18, weight: .black))
                        .foregroundColor(p.ink)
                    Text("Vetro: \(theme.glassLevel.rawValue) · Vittorie: \(stats.totalWins)")
                        .font(BrutalistFont.mono(10, weight: .regular))
                        .foregroundColor(p.muted)
                }
                Spacer()
                Text("GO")
                    .font(BrutalistFont.mono(11, weight: .bold))
                    .foregroundColor(theme.onAccentColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(theme.accentColor)
                    .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 1.5))
            }
        }
        .padding(12)
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
        .brutalistCardShadow(color: p.ink, offset: 3)
    }

    private func paletteTile(_ pal: ThemePalette) -> some View {
        let active = theme.paletteID == pal.id
        let border = active ? theme.accentColor : theme.palette.ink
        let defaultAccentColor = pal.defaultAccent.color(forDark: pal.isDark)

        return Button {
            Haptics.selection()
            theme.selectPalette(pal.id, resetAccent: true)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Rectangle().fill(pal.paper).frame(height: 18).overlay(Rectangle().strokeBorder(pal.ink, lineWidth: 1))
                    Rectangle().fill(pal.surface).frame(height: 18).overlay(Rectangle().strokeBorder(pal.ink, lineWidth: 1))
                    Rectangle().fill(defaultAccentColor).frame(height: 18).overlay(Rectangle().strokeBorder(pal.ink, lineWidth: 1))
                }
                HStack {
                    Text(pal.name)
                        .font(BrutalistFont.mono(11, weight: .bold))
                        .foregroundColor(theme.palette.ink)
                    Spacer()
                    Text(pal.isDark ? "SCURO" : "CHIARO")
                        .font(BrutalistFont.mono(9, weight: .bold))
                        .foregroundColor(theme.palette.muted)
                }
            }
            .padding(9)
            .brutalistBox(fill: theme.palette.surface, border: border, lineWidth: active ? 2.5 : 1.5)
        }
        .buttonStyle(.plain)
    }

    private func accentTile(_ preset: AccentPresetID) -> some View {
        let active = theme.accentID == preset
        let swatch = preset.color(forDark: theme.palette.isDark)

        return Button {
            Haptics.selection()
            theme.accentID = preset
        } label: {
            VStack(spacing: 4) {
                Rectangle()
                    .fill(swatch)
                    .frame(height: 28)
                    .overlay(Rectangle().strokeBorder(theme.palette.ink, lineWidth: active ? 2.5 : 1.5))
                    .overlay {
                        if active {
                            Text("●")
                                .font(.system(size: 11, weight: .black))
                                .foregroundColor(theme.palette.isDark && preset == .grafite ? .black : .white)
                        }
                    }
                Text(preset.rawValue)
                    .font(BrutalistFont.mono(9, weight: .bold))
                    .foregroundColor(theme.palette.ink)
                    .lineLimit(1)
            }
            .padding(5)
            .brutalistBox(fill: theme.palette.surface, border: active ? swatch : theme.palette.ink, lineWidth: active ? 2 : 1)
        }
        .buttonStyle(.plain)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(BrutalistFont.mono(10, weight: .bold))
            .tracking(0.8)
            .foregroundColor(theme.palette.muted)
    }
}
