import SwiftUI

struct CalibrationSheetView: View {
    let headingAccuracy: Double

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer(minLength: 4)

                // Animated Figure-8 (∞) graphic
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate * 1.35
                    FigureEightGraphic(phase: t, accent: QiblaTheme.primaryAccent(for: colorScheme))
                }
                .frame(height: 170)
                .padding(.horizontal, 24)

                VStack(spacing: 8) {
                    Text("Calibrate Compass")
                        .font(.title2.bold())
                        .accessibilityIdentifier("calibrationSheetTitle")

                    Text("Move your iPhone in a smooth figure-8 motion a few times to recalibrate the magnetometer.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }

                // Current accuracy badge
                HStack(spacing: 8) {
                    Image(systemName: headingAccuracy < 0 || headingAccuracy > 25 ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .foregroundStyle(headingAccuracy < 0 || headingAccuracy > 25 ? .orange : QiblaTheme.alignedGreen(for: colorScheme))
                    Text(accuracyDescription)
                        .font(.footnote.weight(.medium))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(QiblaTheme.surface(for: colorScheme), in: Capsule())
                .overlay(Capsule().strokeBorder(QiblaTheme.surfaceBorder(for: colorScheme)))

                VStack(alignment: .leading, spacing: 12) {
                    tipRow(icon: "iphone.radiowaves.left.and.right", text: "Hold your iPhone flat and away from magnets or metal tables.")
                    tipRow(icon: "arrow.triangle.2.circlepath", text: "Tilt and rotate smoothly along the figure-8 path shown above.")
                    tipRow(icon: "case.fill", text: "Magnetic MagSafe cases or wallets can slightly deflect compass readings.")
                }
                .padding(16)
                .background(QiblaTheme.surface(for: colorScheme), in: RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(QiblaTheme.surfaceBorder(for: colorScheme))
                )
                .padding(.horizontal)

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Text("Done")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(QiblaTheme.primaryAccent(for: colorScheme))
                .padding(.horizontal)
                .padding(.bottom, 12)
                .accessibilityIdentifier("calibrationDoneButton")
            }
            .background(QiblaTheme.background(for: colorScheme).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var accuracyDescription: String {
        if headingAccuracy < 0 {
            return "Accuracy: Uncalibrated"
        } else if headingAccuracy > 25 {
            return "Accuracy: Low (±\(Int(headingAccuracy.rounded()))°)"
        } else {
            return "Accuracy: Good (±\(Int(headingAccuracy.rounded()))°)"
        }
    }

    @ViewBuilder
    private func tipRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(QiblaTheme.primaryAccent(for: colorScheme))
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

private struct FigureEightGraphic: View {
    let phase: Double
    let accent: Color

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let cx = w / 2
            let cy = h / 2
            let rx = min(w * 0.38, 125)
            let ry = min(h * 0.36, 56)

            // Lemniscate of Gerono: x = rx * sin(t), y = ry * sin(t) * cos(t)
            let px = cx + rx * sin(phase)
            let py = cy + ry * sin(phase) * cos(phase) * 1.9

            ZStack {
                Path { path in
                    let steps = 120
                    for i in 0...steps {
                        let angle = (Double(i) / Double(steps)) * 2.0 * .pi
                        let x = cx + rx * sin(angle)
                        let y = cy + ry * sin(angle) * cos(angle) * 1.9
                        if i == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                    path.closeSubpath()
                }
                .stroke(
                    accent.opacity(0.35),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [8, 8])
                )

                // Moving iPhone icon tracing the figure-8
                Image(systemName: "iphone")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(accent)
                    .padding(10)
                    .background(.ultraThinMaterial, in: Circle())
                    .shadow(color: accent.opacity(0.25), radius: 8, x: 0, y: 4)
                    .rotationEffect(.degrees(cos(phase) * 18))
                    .position(x: px, y: py)
            }
        }
    }
}
