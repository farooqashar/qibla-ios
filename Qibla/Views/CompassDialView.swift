import SwiftUI

struct CompassDialView: View {
    let headingDegrees: Double
    let qiblaBearing: Double
    let angularDelta: Double
    let isAligned: Bool

    @Environment(\.colorScheme) private var colorScheme
    @State private var continuousHeading: Double = 0
    @State private var continuousDelta: Double = 0
    @State private var hasInitializedAngles = false

    private let dialSize: CGFloat = 296

    var body: some View {
        let alignedColor = QiblaTheme.alignedGreen(for: colorScheme)
        let goldColor = QiblaTheme.gold(for: colorScheme)
        let primaryColor = QiblaTheme.primaryAccent(for: colorScheme)
        let activeColor = isAligned ? alignedColor : goldColor

        ZStack {
            // Subtle aligned glow halo
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            alignedColor.opacity(isAligned ? 0.30 : 0.0),
                            alignedColor.opacity(0.0)
                        ],
                        center: .center,
                        startRadius: dialSize * 0.38,
                        endRadius: dialSize * 0.62
                    )
                )
                .frame(width: dialSize + 52, height: dialSize + 52)
                .animation(.easeInOut(duration: 0.25), value: isAligned)

            // Fixed top alignment notch (phone top direction)
            VStack {
                TrianglePointer()
                    .fill(isAligned ? alignedColor : primaryColor)
                    .frame(width: 14, height: 10)
                    .rotationEffect(.degrees(180))
                    .offset(y: -12)
                Spacer()
            }
            .frame(height: dialSize + 18)

            // Outer dial background
            Circle()
                .fill(QiblaTheme.dialFace(for: colorScheme))
                .frame(width: dialSize, height: dialSize)
                .shadow(
                    color: (isAligned ? alignedColor : Color.black).opacity(colorScheme == .dark ? 0.38 : 0.12),
                    radius: isAligned ? 22 : 16,
                    x: 0,
                    y: 8
                )

            // Outer ring border (turns vibrant green when aligned)
            Circle()
                .strokeBorder(
                    isAligned ? alignedColor : goldColor.opacity(0.55),
                    lineWidth: isAligned ? 4.5 : 2.5
                )
                .frame(width: dialSize, height: dialSize)
                .animation(.easeInOut(duration: 0.22), value: isAligned)

            // Rotating compass rose (ticks + N/E/S/W)
            ZStack {
                // Degree ticks
                ForEach(0..<72, id: \.self) { index in
                    let isCardinal = index % 18 == 0
                    let isMajor = index % 6 == 0
                    Rectangle()
                        .fill(
                            isCardinal
                                ? (index == 0 ? Color.red.opacity(0.85) : primaryColor)
                                : Color.primary.opacity(isMajor ? 0.42 : 0.18)
                        )
                        .frame(
                            width: isCardinal ? 2.5 : (isMajor ? 1.5 : 1.0),
                            height: isCardinal ? 14 : (isMajor ? 10 : 6)
                        )
                        .offset(y: -(dialSize / 2) + (isCardinal ? 13 : 10))
                        .rotationEffect(.degrees(Double(index) * 5.0))
                }

                // Cardinal labels
                cardinalLabel("N", angle: 0, isNorth: true)
                cardinalLabel("E", angle: 90, isNorth: false)
                cardinalLabel("S", angle: 180, isNorth: false)
                cardinalLabel("W", angle: 270, isNorth: false)

                // Subtle inner ring
                Circle()
                    .strokeBorder(
                        Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.08),
                        lineWidth: 1
                    )
                    .frame(width: dialSize * 0.62, height: dialSize * 0.62)
            }
            .rotationEffect(.degrees(-continuousHeading))
            .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.85), value: continuousHeading)

            // Big Qibla Arrow pointing to the Kaaba
            ZStack {
                // Arrow shaft & head
                QiblaArrowShape()
                    .fill(
                        LinearGradient(
                            colors: isAligned
                                ? [alignedColor, alignedColor.opacity(0.75)]
                                : [goldColor, primaryColor],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 46, height: 176)
                    .offset(y: -14)
                    .shadow(color: activeColor.opacity(0.32), radius: 8, x: 0, y: 4)

                // Kaaba emblem near the tip of the arrow
                KaabaBadgeView(isAligned: isAligned, accentColor: activeColor)
                    .offset(y: -(dialSize / 2) + 46)
            }
            .rotationEffect(.degrees(continuousDelta))
            .animation(.interactiveSpring(response: 0.25, dampingFraction: 0.82), value: continuousDelta)

            // Center pivot hub
            Circle()
                .fill(QiblaTheme.dialFace(for: colorScheme))
                .frame(width: 24, height: 24)
                .overlay(
                    Circle()
                        .strokeBorder(activeColor, lineWidth: 3)
                )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("compassDial")
        .accessibilityLabel(isAligned ? "Compass aligned with Qibla" : "Qibla compass")
        .accessibilityValue("\(Int(qiblaBearing.rounded())) degrees")
        .onAppear {
            if !hasInitializedAngles {
                continuousHeading = headingDegrees
                continuousDelta = angularDelta
                hasInitializedAngles = true
            }
        }
        .onChange(of: headingDegrees) { _, newValue in
            continuousHeading = unwrappedAngle(from: continuousHeading, to: newValue)
        }
        .onChange(of: angularDelta) { _, newValue in
            continuousDelta = unwrappedAngle(from: continuousDelta, to: newValue)
        }
    }

    @ViewBuilder
    private func cardinalLabel(_ text: String, angle: Double, isNorth: Bool) -> some View {
        Text(text)
            .font(.system(size: isNorth ? 16 : 14, weight: isNorth ? .bold : .semibold, design: .rounded))
            .foregroundStyle(isNorth ? Color.red.opacity(0.9) : QiblaTheme.secondaryText(for: colorScheme))
            .rotationEffect(.degrees(-angle))
            .offset(y: -(dialSize / 2) + 34)
            .rotationEffect(.degrees(angle))
    }

    /// Computes a continuous angle near `current` congruent to `target` mod 360 so rotation never spins the long way.
    private func unwrappedAngle(from current: Double, to target: Double) -> Double {
        let diff = QiblaCalculator.shortestAngularDelta(from: current, to: target)
        return current + diff
    }
}

private struct KaabaBadgeView: View {
    let isAligned: Bool
    let accentColor: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(isAligned ? accentColor : Color.black.opacity(0.85))
                .frame(width: 34, height: 34)
                .overlay(
                    Circle()
                        .strokeBorder(Color.white.opacity(0.9), lineWidth: 2)
                )
                .shadow(color: accentColor.opacity(0.45), radius: 6, x: 0, y: 2)

            // Stylized Kaaba cube with gold Kiswah band
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(red: 0.10, green: 0.10, blue: 0.12))
                .frame(width: 15, height: 15)
                .overlay(
                    VStack(spacing: 0) {
                        Spacer().frame(height: 3)
                        Rectangle()
                            .fill(Color(red: 0.95, green: 0.80, blue: 0.36))
                            .frame(height: 2.5)
                        Spacer()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .strokeBorder(Color(red: 0.95, green: 0.80, blue: 0.36).opacity(0.85), lineWidth: 0.9)
                )
        }
    }
}

private struct QiblaArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midX = rect.midX
        let tipY = rect.minY
        let shoulderY = rect.minY + rect.height * 0.44
        let notchY = rect.minY + rect.height * 0.54
        let tailY = rect.maxY

        // Upper pointer spearhead
        path.move(to: CGPoint(x: midX, y: tipY))
        path.addLine(to: CGPoint(x: rect.maxX, y: shoulderY))
        path.addLine(to: CGPoint(x: midX + 6, y: notchY))
        path.addLine(to: CGPoint(x: midX + 4, y: tailY - 12))
        path.addLine(to: CGPoint(x: midX, y: tailY))
        path.addLine(to: CGPoint(x: midX - 4, y: tailY - 12))
        path.addLine(to: CGPoint(x: midX - 6, y: notchY))
        path.addLine(to: CGPoint(x: rect.minX, y: shoulderY))
        path.closeSubpath()
        return path
    }
}

private struct TrianglePointer: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
