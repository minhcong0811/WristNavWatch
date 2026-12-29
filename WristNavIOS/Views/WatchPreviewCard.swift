import SwiftUI

/// Realistic Apple Watch SE 44mm dark aluminum bezel preview reflecting all live display customization settings.
struct WatchPreviewCard: View {
    let settings: DisplaySettings
    let connectionStatusText: String
    let isConnected: Bool

    private var previewSnapshot: NavigationSnapshot {
        NavigationSnapshot(
            isNavigating: true,
            isSimulating: true,
            maneuver: .turnRight,
            roundaboutExit: nil,
            distanceToTurnMeters: 200,
            streetName: settings.language == .vi ? "Đường Láng" : "Láng Hạ",
            instruction: "",
            nextManeuver: .slightLeft,
            nextStreetName: settings.language == .vi ? "Nguyễn Chí Thanh" : "Kim Mã",
            remainingDistanceMeters: 4200,
            remainingDurationSeconds: 720,
            etaTimestamp: Date().addingTimeInterval(720).timeIntervalSince1970,
            currentSpeedKmh: 34,
            currentStepIndex: 1,
            totalSteps: 6,
            currentLocation: nil,
            phoneBatteryLevel: 0.85,
            destinationName: "Đường Láng",
            timestamp: Date().timeIntervalSince1970
        )
    }

    var body: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .trailing) {
                // Digital Crown & Side Button
                VStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color(white: 0.32))
                        .frame(width: 9, height: 34)
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color(white: 0.25))
                        .frame(width: 6, height: 48)
                }
                .offset(x: 6, y: -12)

                // Apple Watch SE Body
                ZStack {
                    RoundedRectangle(cornerRadius: 44, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.22), Color(white: 0.10)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 196, height: 236)
                        .overlay(
                            RoundedRectangle(cornerRadius: 44, style: .continuous)
                                .stroke(Color(white: 0.38).opacity(0.6), lineWidth: 1.5)
                        )

                    // Pure-black OLED Screen
                    ZStack {
                        Color.black

                        if settings.showAuraGlow {
                            RadialGradient(
                                colors: [settings.accentColor.color.opacity(0.32), .clear],
                                center: .bottom,
                                startRadius: 4,
                                endRadius: 110
                            )
                        }

                        VStack(spacing: 4) {
                            Spacer(minLength: 8)

                            ManeuverArrowView(
                                maneuver: previewSnapshot.maneuver,
                                size: CGFloat(min(84, max(44, settings.arrowSize))),
                                tint: .white
                            )

                            Text(GeoMath.formatDistance(
                                previewSnapshot.distanceToTurnMeters,
                                unit: settings.distanceUnit,
                                language: settings.language
                            ))
                            .font(.system(size: CGFloat(min(36, max(20, settings.distanceFontSize))), weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .monospacedDigit()

                            if settings.showStreetName {
                                Text(previewSnapshot.streetName)
                                    .font(.system(size: CGFloat(min(21, max(12, settings.streetFontSize))), weight: .semibold))
                                    .foregroundStyle(settings.accentColor.color)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 8)
                            }

                            Spacer(minLength: 6)

                            if settings.showRemainingTrip {
                                Text(
                                    "\(GeoMath.formatDuration(previewSnapshot.remainingDurationSeconds, language: settings.language)) · \(GeoMath.formatDistance(previewSnapshot.remainingDistanceMeters, unit: settings.distanceUnit, language: settings.language))"
                                )
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color(white: 0.72))
                            }

                            if settings.showETA {
                                Text(GeoMath.formatETA(Date(timeIntervalSince1970: previewSnapshot.etaTimestamp), language: settings.language))
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Color(white: 0.62))
                            }
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 8)
                    }
                    .frame(width: 174, height: 214)
                    .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                }
            }
            .shadow(color: .black.opacity(0.35), radius: 14, y: 8)

            // Connection Status Pill
            HStack(spacing: 6) {
                Circle()
                    .fill(isConnected ? Color(red: 0x4C / 255.0, green: 0xD9 / 255.0, blue: 0x64 / 255.0) : .orange)
                    .frame(width: 7, height: 7)
                Text(connectionStatusText)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Color(.tertiarySystemBackground))
            .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
