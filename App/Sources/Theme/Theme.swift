import SwiftUI
import ViceCityKit

/// Identità visiva Vice City: nero profondo, neon rosa/viola, tramonto corallo-arancio, blu oceano/turchese.
enum VC {
    static let night = Color(red: 0.035, green: 0.027, blue: 0.075)
    static let panel = Color(red: 0.075, green: 0.062, blue: 0.125)
    static let anthracite = Color(red: 0.16, green: 0.15, blue: 0.20)
    static let pink = Color(red: 1.00, green: 0.22, blue: 0.62)
    static let fuchsia = Color(red: 0.86, green: 0.15, blue: 0.82)
    static let coral = Color(red: 1.00, green: 0.42, blue: 0.40)
    static let orange = Color(red: 1.00, green: 0.60, blue: 0.20)
    static let purple = Color(red: 0.50, green: 0.25, blue: 0.95)
    static let ocean = Color(red: 0.08, green: 0.30, blue: 0.75)
    static let turquoise = Color(red: 0.10, green: 0.85, blue: 0.85)

    static let sunset = LinearGradient(colors: [pink, orange], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let neon = LinearGradient(colors: [purple, fuchsia], startPoint: .leading, endPoint: .trailing)
    static let sea = LinearGradient(colors: [ocean, turquoise], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let dusk = LinearGradient(colors: [pink, purple], startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Colore per gruppo di categorie della mappa.
    static func color(forGroup group: String) -> Color {
        switch group {
        case "Crime": return pink
        case "Cars and travel": return turquoise
        case "Collectibles", "Collectible cards": return orange
        case "Stunts and races": return purple
        case "Activities": return coral
        case "Shops and services", "Clothing and shoe stores": return fuchsia
        case "Landmarks": return Color(white: 0.7)
        case "Food and drink": return Color(red: 1, green: 0.8, blue: 0.3)
        default: return turquoise
        }
    }
}

extension Font {
    /// Titoli: pesante, corsivo, arrotondato (sensazione automobilistica/gaming, senza font con licenza).
    static func vcTitle(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded).italic() }
}

struct Panel: ViewModifier {
    var glow: Color = VC.purple
    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(VC.panel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(glow.opacity(0.35), lineWidth: 1))
    }
}

extension View {
    func panel(glow: Color = VC.purple) -> some View { modifier(Panel(glow: glow)) }

    /// Sfondo scuro uniforme per le schermate.
    func vcScreen() -> some View {
        self.scrollContentBackground(.hidden)
            .background(VC.night.ignoresSafeArea())
            .toolbarBackground(VC.night, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(.vcTitle(13))
            .foregroundStyle(VC.sunset)
            .tracking(1.2)
    }
}

struct StatBar: View {
    let label: String
    let value: Double?
    var body: some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary).frame(width: 96, alignment: .leading)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(VC.anthracite)
                    if let value {
                        Capsule().fill(VC.neon).frame(width: g.size.width * min(max(value / 10, 0), 1))
                    }
                }
            }
            .frame(height: 8)
            Text(value.map { String(format: "%.1f", $0) } ?? "N/D")
                .font(.caption.monospacedDigit()).frame(width: 34, alignment: .trailing)
        }
    }
}

/// Link di attribuzione richiesto dalla licenza GTA Town ("Data: GTA Town" verso la scheda del record).
struct AttributionLink: View {
    let provenance: Provenance
    var body: some View {
        if let s = provenance.url, let url = URL(string: s) {
            Link(destination: url) {
                Label(provenance.sourceID == GTATown.sourceID ? "Data: GTA Town" : provenance.attribution, systemImage: "link")
                    .font(.footnote)
            }
        } else {
            Text(provenance.attribution).font(.footnote).foregroundStyle(.secondary)
        }
    }
}

extension Color {
    /// "#rrggbb" → Color; valori non validi diventano grigio (mai un crash per un dato difettoso).
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard h.count == 6, let v = UInt32(h, radix: 16) else { self = .gray; return }
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

struct Swatches: View {
    let hexes: [String]
    var limit = 8
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(hexes.prefix(limit).enumerated()), id: \.offset) { _, h in
                Circle().fill(Color(hex: h)).frame(width: 14, height: 14)
                    .overlay(Circle().strokeBorder(.white.opacity(0.25), lineWidth: 0.5))
            }
        }
        .accessibilityHidden(true)
    }
}
