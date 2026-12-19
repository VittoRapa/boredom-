import SwiftUI
import Combine

enum ThemePaletteID: String, CaseIterable, Identifiable {
    case carta = "CARTA"
    case gesso = "GESSO"
    case matcha = "MATCHA"
    case ossidiana = "OSSIDIANA"
    case notte = "NOTTE"
    case ambra = "AMBRA"

    var id: String { rawValue }
}

enum AccentPresetID: String, CaseIterable, Identifiable {
    case vermiglio = "VERM"
    case cobalto = "COB"
    case smeraldo = "SMER"
    case ambra = "AMBR"
    case fucsia = "FUCS"
    case ciano = "CIAN"
    case viola = "VIOL"
    case grafite = "GRAF"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .vermiglio: return "VERMIGLIO"
        case .cobalto: return "COBALTO"
        case .smeraldo: return "SMERALDO"
        case .ambra: return "AMBRA"
        case .fucsia: return "FUCSIA"
        case .ciano: return "CIANO"
        case .viola: return "VIOLA"
        case .grafite: return "GRAFITE"
        }
    }

    func color(forDark isDark: Bool) -> Color {
        switch self {
        case .vermiglio:
            return isDark ? Color(red: 255 / 255, green: 84 / 255, blue: 54 / 255) : Color(red: 209 / 255, green: 49 / 255, blue: 21 / 255)
        case .cobalto:
            return isDark ? Color(red: 76 / 255, green: 141 / 255, blue: 255 / 255) : Color(red: 15 / 255, green: 82 / 255, blue: 214 / 255)
        case .smeraldo:
            return isDark ? Color(red: 52 / 255, green: 211 / 255, blue: 153 / 255) : Color(red: 24 / 255, green: 112 / 255, blue: 70 / 255)
        case .ambra:
            return isDark ? Color(red: 245 / 255, green: 168 / 255, blue: 32 / 255) : Color(red: 194 / 255, green: 108 / 255, blue: 0 / 255)
        case .fucsia:
            return isDark ? Color(red: 255 / 255, green: 92 / 255, blue: 170 / 255) : Color(red: 196 / 255, green: 28 / 255, blue: 108 / 255)
        case .ciano:
            return isDark ? Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255) : Color(red: 12 / 255, green: 118 / 255, blue: 150 / 255)
        case .viola:
            return isDark ? Color(red: 167 / 255, green: 139 / 255, blue: 250 / 255) : Color(red: 102 / 255, green: 56 / 255, blue: 196 / 255)
        case .grafite:
            return isDark ? Color(red: 229 / 255, green: 229 / 255, blue: 224 / 255) : Color(red: 52 / 255, green: 54 / 255, blue: 58 / 255)
        }
    }
}

enum GlassIntensity: String, CaseIterable, Identifiable {
    case off = "OFF"
    case soft = "LIEVE"
    case strong = "FORTE"

    var id: String { rawValue }
}

struct ThemePalette: Identifiable {
    let id: ThemePaletteID
    let name: String
    let isDark: Bool
    let paper: Color
    let surface: Color
    let paperAlt: Color
    let ink: Color
    let muted: Color
    let defaultAccent: AccentPresetID
    let success: Color
    let successSoft: Color
    let warning: Color
    let warningSoft: Color
    let info: Color
    let infoSoft: Color
    let accentSoftBase: Color
    let boardLight: Color
    let boardDark: Color
    let boardSelect: Color
    let orbPrimary: Color
    let orbSecondary: Color

    static let carta = ThemePalette(
        id: .carta,
        name: "CARTA",
        isDark: false,
        paper: Color(red: 244 / 255, green: 241 / 255, blue: 234 / 255),
        surface: Color.white,
        paperAlt: Color(red: 234 / 255, green: 230 / 255, blue: 220 / 255),
        ink: Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255),
        muted: Color(red: 90 / 255, green: 87 / 255, blue: 79 / 255),
        defaultAccent: .vermiglio,
        success: Color(red: 30 / 255, green: 92 / 255, blue: 58 / 255),
        successSoft: Color(red: 225 / 255, green: 236 / 255, blue: 230 / 255),
        warning: Color(red: 154 / 255, green: 99 / 255, blue: 0 / 255),
        warningSoft: Color(red: 245 / 255, green: 236 / 255, blue: 215 / 255),
        info: Color(red: 28 / 255, green: 78 / 255, blue: 128 / 255),
        infoSoft: Color(red: 224 / 255, green: 234 / 255, blue: 244 / 255),
        accentSoftBase: Color(red: 246 / 255, green: 228 / 255, blue: 224 / 255),
        boardLight: Color(red: 240 / 255, green: 236 / 255, blue: 225 / 255),
        boardDark: Color(red: 194 / 255, green: 187 / 255, blue: 172 / 255),
        boardSelect: Color(red: 242 / 255, green: 214 / 255, blue: 148 / 255),
        orbPrimary: Color(red: 225 / 255, green: 216 / 255, blue: 198 / 255),
        orbSecondary: Color(red: 238 / 255, green: 218 / 255, blue: 210 / 255)
    )

    static let gesso = ThemePalette(
        id: .gesso,
        name: "GESSO",
        isDark: false,
        paper: Color(red: 236 / 255, green: 240 / 255, blue: 245 / 255),
        surface: Color(red: 252 / 255, green: 253 / 255, blue: 255 / 255),
        paperAlt: Color(red: 222 / 255, green: 228 / 255, blue: 236 / 255),
        ink: Color(red: 14 / 255, green: 17 / 255, blue: 24 / 255),
        muted: Color(red: 78 / 255, green: 87 / 255, blue: 102 / 255),
        defaultAccent: .cobalto,
        success: Color(red: 18 / 255, green: 104 / 255, blue: 72 / 255),
        successSoft: Color(red: 218 / 255, green: 238 / 255, blue: 229 / 255),
        warning: Color(red: 158 / 255, green: 98 / 255, blue: 0 / 255),
        warningSoft: Color(red: 244 / 255, green: 235 / 255, blue: 212 / 255),
        info: Color(red: 15 / 255, green: 82 / 255, blue: 214 / 255),
        infoSoft: Color(red: 219 / 255, green: 230 / 255, blue: 250 / 255),
        accentSoftBase: Color(red: 219 / 255, green: 230 / 255, blue: 250 / 255),
        boardLight: Color(red: 238 / 255, green: 242 / 255, blue: 247 / 255),
        boardDark: Color(red: 178 / 255, green: 190 / 255, blue: 206 / 255),
        boardSelect: Color(red: 246 / 255, green: 219 / 255, blue: 138 / 255),
        orbPrimary: Color(red: 196 / 255, green: 216 / 255, blue: 245 / 255),
        orbSecondary: Color(red: 210 / 255, green: 222 / 255, blue: 236 / 255)
    )

    static let matcha = ThemePalette(
        id: .matcha,
        name: "MATCHA",
        isDark: false,
        paper: Color(red: 237 / 255, green: 241 / 255, blue: 232 / 255),
        surface: Color(red: 251 / 255, green: 252 / 255, blue: 248 / 255),
        paperAlt: Color(red: 220 / 255, green: 228 / 255, blue: 214 / 255),
        ink: Color(red: 18 / 255, green: 26 / 255, blue: 20 / 255),
        muted: Color(red: 76 / 255, green: 90 / 255, blue: 78 / 255),
        defaultAccent: .smeraldo,
        success: Color(red: 24 / 255, green: 102 / 255, blue: 62 / 255),
        successSoft: Color(red: 216 / 255, green: 236 / 255, blue: 224 / 255),
        warning: Color(red: 146 / 255, green: 98 / 255, blue: 8 / 255),
        warningSoft: Color(red: 242 / 255, green: 234 / 255, blue: 208 / 255),
        info: Color(red: 28 / 255, green: 88 / 255, blue: 122 / 255),
        infoSoft: Color(red: 220 / 255, green: 234 / 255, blue: 242 / 255),
        accentSoftBase: Color(red: 218 / 255, green: 236 / 255, blue: 224 / 255),
        boardLight: Color(red: 238 / 255, green: 242 / 255, blue: 233 / 255),
        boardDark: Color(red: 168 / 255, green: 184 / 255, blue: 160 / 255),
        boardSelect: Color(red: 238 / 255, green: 214 / 255, blue: 142 / 255),
        orbPrimary: Color(red: 196 / 255, green: 218 / 255, blue: 192 / 255),
        orbSecondary: Color(red: 218 / 255, green: 226 / 255, blue: 206 / 255)
    )

    static let ossidiana = ThemePalette(
        id: .ossidiana,
        name: "OSSIDIANA",
        isDark: true,
        paper: Color(red: 11 / 255, green: 12 / 255, blue: 14 / 255),
        surface: Color(red: 24 / 255, green: 26 / 255, blue: 30 / 255),
        paperAlt: Color(red: 36 / 255, green: 39 / 255, blue: 45 / 255),
        ink: Color(red: 242 / 255, green: 239 / 255, blue: 233 / 255),
        muted: Color(red: 156 / 255, green: 154 / 255, blue: 148 / 255),
        defaultAccent: .vermiglio,
        success: Color(red: 52 / 255, green: 199 / 255, blue: 128 / 255),
        successSoft: Color(red: 20 / 255, green: 52 / 255, blue: 38 / 255),
        warning: Color(red: 245 / 255, green: 176 / 255, blue: 48 / 255),
        warningSoft: Color(red: 60 / 255, green: 44 / 255, blue: 18 / 255),
        info: Color(red: 96 / 255, green: 174 / 255, blue: 255 / 255),
        infoSoft: Color(red: 20 / 255, green: 44 / 255, blue: 72 / 255),
        accentSoftBase: Color(red: 62 / 255, green: 26 / 255, blue: 22 / 255),
        boardLight: Color(red: 220 / 255, green: 216 / 255, blue: 208 / 255),
        boardDark: Color(red: 112 / 255, green: 110 / 255, blue: 106 / 255),
        boardSelect: Color(red: 224 / 255, green: 180 / 255, blue: 84 / 255),
        orbPrimary: Color(red: 64 / 255, green: 30 / 255, blue: 26 / 255),
        orbSecondary: Color(red: 36 / 255, green: 40 / 255, blue: 52 / 255)
    )

    static let notte = ThemePalette(
        id: .notte,
        name: "NOTTE",
        isDark: true,
        paper: Color(red: 9 / 255, green: 15 / 255, blue: 26 / 255),
        surface: Color(red: 18 / 255, green: 28 / 255, blue: 44 / 255),
        paperAlt: Color(red: 28 / 255, green: 42 / 255, blue: 64 / 255),
        ink: Color(red: 230 / 255, green: 238 / 255, blue: 248 / 255),
        muted: Color(red: 138 / 255, green: 156 / 255, blue: 182 / 255),
        defaultAccent: .ciano,
        success: Color(red: 56 / 255, green: 211 / 255, blue: 153 / 255),
        successSoft: Color(red: 16 / 255, green: 52 / 255, blue: 48 / 255),
        warning: Color(red: 250 / 255, green: 184 / 255, blue: 64 / 255),
        warningSoft: Color(red: 56 / 255, green: 44 / 255, blue: 22 / 255),
        info: Color(red: 76 / 255, green: 182 / 255, blue: 255 / 255),
        infoSoft: Color(red: 18 / 255, green: 48 / 255, blue: 82 / 255),
        accentSoftBase: Color(red: 20 / 255, green: 54 / 255, blue: 80 / 255),
        boardLight: Color(red: 214 / 255, green: 224 / 255, blue: 238 / 255),
        boardDark: Color(red: 92 / 255, green: 112 / 255, blue: 140 / 255),
        boardSelect: Color(red: 228 / 255, green: 192 / 255, blue: 92 / 255),
        orbPrimary: Color(red: 18 / 255, green: 62 / 255, blue: 96 / 255),
        orbSecondary: Color(red: 24 / 255, green: 42 / 255, blue: 74 / 255)
    )

    static let ambra = ThemePalette(
        id: .ambra,
        name: "AMBRA",
        isDark: true,
        paper: Color(red: 14 / 255, green: 12 / 255, blue: 9 / 255),
        surface: Color(red: 26 / 255, green: 23 / 255, blue: 18 / 255),
        paperAlt: Color(red: 40 / 255, green: 34 / 255, blue: 26 / 255),
        ink: Color(red: 245 / 255, green: 235 / 255, blue: 218 / 255),
        muted: Color(red: 168 / 255, green: 152 / 255, blue: 126 / 255),
        defaultAccent: .ambra,
        success: Color(red: 122 / 255, green: 208 / 255, blue: 116 / 255),
        successSoft: Color(red: 30 / 255, green: 52 / 255, blue: 28 / 255),
        warning: Color(red: 245 / 255, green: 176 / 255, blue: 42 / 255),
        warningSoft: Color(red: 62 / 255, green: 44 / 255, blue: 16 / 255),
        info: Color(red: 112 / 255, green: 184 / 255, blue: 232 / 255),
        infoSoft: Color(red: 24 / 255, green: 44 / 255, blue: 62 / 255),
        accentSoftBase: Color(red: 64 / 255, green: 44 / 255, blue: 16 / 255),
        boardLight: Color(red: 232 / 255, green: 220 / 255, blue: 196 / 255),
        boardDark: Color(red: 132 / 255, green: 112 / 255, blue: 86 / 255),
        boardSelect: Color(red: 238 / 255, green: 186 / 255, blue: 74 / 255),
        orbPrimary: Color(red: 78 / 255, green: 50 / 255, blue: 16 / 255),
        orbSecondary: Color(red: 46 / 255, green: 34 / 255, blue: 20 / 255)
    )

    static let all: [ThemePalette] = [.carta, .gesso, .matcha, .ossidiana, .notte, .ambra]
}

final class ThemeStore: ObservableObject {
    static let shared = ThemeStore()

    private let defaults = UserDefaults.standard
    private let paletteKey = "boredom.theme.palette.v1"
    private let accentKey = "boredom.theme.accent.v1"
    private let glassKey = "boredom.theme.glass.v1"
    private let minimalMotionKey = "boredom.theme.minimalMotion.v1"

    @Published var paletteID: ThemePaletteID {
        didSet { defaults.set(paletteID.rawValue, forKey: paletteKey) }
    }

    @Published var accentID: AccentPresetID {
        didSet { defaults.set(accentID.rawValue, forKey: accentKey) }
    }

    @Published var glassLevel: GlassIntensity {
        didSet { defaults.set(glassLevel.rawValue, forKey: glassKey) }
    }

    @Published var minimalMotion: Bool {
        didSet { defaults.set(minimalMotion, forKey: minimalMotionKey) }
    }

    init() {
        let savedPalette = defaults.string(forKey: paletteKey).flatMap(ThemePaletteID.init(rawValue:)) ?? .carta
        let savedAccent = defaults.string(forKey: accentKey).flatMap(AccentPresetID.init(rawValue:)) ?? .vermiglio
        let savedGlass = defaults.string(forKey: glassKey).flatMap(GlassIntensity.init(rawValue:)) ?? .soft
        let savedMotion: Bool
        if defaults.object(forKey: minimalMotionKey) == nil {
            savedMotion = true
        } else {
            savedMotion = defaults.bool(forKey: minimalMotionKey)
        }
        self.paletteID = savedPalette
        self.accentID = savedAccent
        self.glassLevel = savedGlass
        self.minimalMotion = savedMotion
    }

    var palette: ThemePalette {
        ThemePalette.all.first(where: { $0.id == paletteID }) ?? .carta
    }

    var accentColor: Color {
        accentID.color(forDark: palette.isDark)
    }

    var onAccentColor: Color {
        if palette.isDark && accentID == .grafite {
            return Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)
        }
        return Color.white
    }

    var onInkColor: Color {
        palette.isDark ? palette.paper : Color.white
    }

    var accentSoftColor: Color {
        if accentID == palette.defaultAccent {
            return palette.accentSoftBase
        }
        return accentColor.opacity(palette.isDark ? 0.24 : 0.14)
    }

    var surfaceTintOpacity: Double {
        switch glassLevel {
        case .off: return 1.0
        case .soft: return palette.isDark ? 0.72 : 0.78
        case .strong: return palette.isDark ? 0.48 : 0.56
        }
    }

    var glassSpecOpacity: Double {
        switch glassLevel {
        case .off: return 0.0
        case .soft: return palette.isDark ? 0.16 : 0.52
        case .strong: return palette.isDark ? 0.28 : 0.74
        }
    }

    func selectPalette(_ id: ThemePaletteID, resetAccent: Bool = true) {
        paletteID = id
        if resetAccent {
            accentID = palette.defaultAccent
        }
    }
}
