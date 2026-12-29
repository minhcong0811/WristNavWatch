import SwiftUI

/// Dedicated pure-black OLED turn-by-turn screen designed for Apple Watch SE 40mm & 44mm.
/// Automatically switches to the mini-map in Smart Mode when within `smartMapTriggerMeters` of a turn.
struct TurnByTurnView: View {
    @EnvironmentObject var watchState: WatchAppState
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    let snapshot: NavigationSnapshot
    var isPreviewOverlay: Bool = false

    private var settings: DisplaySettings { watchState.displaySettings }

    var body: some View {
        if !isPreviewOverlay && (settings.displayMode == .map || watchState.shouldShowMiniMapInSmartMode) {
            WatchMiniMapView(compactOverlay: true)
        } else {
            arrowModeBody
        }
    }

    private var arrowModeBody: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if settings.showAuraGlow && !isLuminanceReduced {
                RadialGradient(
                    colors: [settings.accentColor.color.opacity(0.30), .clear],
                    center: .bottom,
                    startRadius: 2,
                    endRadius: 95
                )
                .ignoresSafeArea()
            }

            VStack(spacing: 3) {
                // Optional subtle simulation badge
                if snapshot.isSimulating && !isPreviewOverlay {
                    Text(L10n.t("sim_badge", lang: settings.language))
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(settings.accentColor.color.opacity(0.9))
                        .clipShape(Capsule())
                }

                Spacer(minLength: 0)

                // Large crisp directional arrow
                ManeuverArrowView(
                    maneuver: snapshot.maneuver,
                    roundaboutExit: snapshot.roundaboutExit,
                    size: CGFloat(min(74, max(44, settings.arrowSize))),
                    tint: snapshot.maneuver == .arrive ? settings.accentColor.color : .white
                )

                // Bold distance to next turn (or Arrived label)
                Text(
                    snapshot.maneuver == .arrive
                        ? L10n.t("arrived_title", lang: settings.language)
                        : GeoMath.formatDistance(
                            snapshot.distanceToTurnMeters,
                            unit: settings.distanceUnit,
                            language: settings.language
                        )
                )
                .font(.system(size: CGFloat(min(34, max(20, settings.distanceFontSize))), weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
                .minimumScaleFactor(0.75)
                .lineLimit(1)

                // Street name in chosen accent color
                if settings.showStreetName && !snapshot.streetName.isEmpty {
                    Text(snapshot.streetName)
                        .font(.system(size: CGFloat(min(20, max(12, settings.streetFontSize))), weight: .semibold))
                        .foregroundStyle(settings.accentColor.color)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.78)
                        .padding(.horizontal, 6)
                }

                // Optional next-turn hint
                if settings.showNextTurn, let nextM = snapshot.nextManeuver, snapshot.maneuver != .arrive {
                    HStack(spacing: 4) {
                        Text(L10n.t("next_turn_prefix", lang: settings.language))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.6))
                        Image(systemName: nextM.sfSymbolName)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(.top, 1)
                }

                Spacer(minLength: 2)

                // Bottom pinned trip summary & ETA
                VStack(spacing: 1) {
                    if settings.showRemainingTrip && snapshot.maneuver != .arrive {
                        Text(
                            "\(GeoMath.formatDuration(snapshot.remainingDurationSeconds, language: settings.language)) · \(GeoMath.formatDistance(snapshot.remainingDistanceMeters, unit: settings.distanceUnit, language: settings.language))"
                        )
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color(white: 0.74))
                        .minimumScaleFactor(0.8)
                        .lineLimit(1)
                    }

                    if settings.showETA && snapshot.maneuver != .arrive {
                        Text(GeoMath.formatETA(Date(timeIntervalSince1970: snapshot.etaTimestamp), language: settings.language))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color(white: 0.62))
                    }
                }
                .padding(.bottom, 4)
            }
            .padding(.horizontal, 6)
            .padding(.top, 2)
        }
    }
}
