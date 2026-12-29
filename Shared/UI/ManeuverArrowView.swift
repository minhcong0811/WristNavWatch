import SwiftUI

/// High-contrast maneuver icon renderer shared between iPhone preview and Apple Watch SE screen.
struct ManeuverArrowView: View {
    let maneuver: ManeuverType
    var roundaboutExit: Int? = nil
    var size: CGFloat = 64
    var tint: Color = .white

    var body: some View {
        Group {
            if maneuver == .roundabout, let exit = roundaboutExit, exit > 0 {
                ZStack {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: size * 0.85, weight: .bold))
                        .foregroundStyle(tint)
                    Text("\(exit)")
                        .font(.system(size: max(12, size * 0.34), weight: .heavy, design: .rounded))
                        .foregroundStyle(tint)
                }
            } else {
                Image(systemName: maneuver.sfSymbolName)
                    .font(.system(size: size * 0.82, weight: .bold))
                    .foregroundStyle(tint)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(Text(maneuver.rawValue))
    }
}
