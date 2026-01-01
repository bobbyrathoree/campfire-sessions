import SwiftUI

// MARK: - Isometric Projection Helpers

/// Utilities for isometric 2.5D projection
enum IsometricProjection {
    /// Standard isometric angle (30 degrees)
    static let angle: Double = 30

    /// Vertical compression ratio for isometric view
    static let heightRatio: CGFloat = 0.5

    /// Convert 3D coordinates to 2D isometric projection
    static func project(x: CGFloat, y: CGFloat, z: CGFloat) -> CGPoint {
        let angleRad = CGFloat.pi / 6 // 30 degrees
        let isoX = (x - y) * cos(angleRad)
        let isoY = (x + y) * sin(angleRad) - z
        return CGPoint(x: isoX, y: isoY)
    }
}

// MARK: - Hexagon Shape

/// Regular hexagon shape for geometric UI elements
struct Hexagon: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2

        for i in 0..<6 {
            let angle = CGFloat(i) / 6 * .pi * 2 - .pi / 2
            let point = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )

            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()

        return path
    }
}

// MARK: - Isometric Block

/// A single isometric block (cube-like shape viewed from above)
struct IsometricBlock: Shape {
    let topWidth: CGFloat
    let topDepth: CGFloat
    let height: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)

        // Isometric angles
        let angleLeft = CGFloat.pi * 7 / 6  // 210 degrees
        let angleRight = CGFloat.pi * 11 / 6 // 330 degrees

        // Calculate vertices
        // Top face (diamond shape)
        let topCenter = CGPoint(x: center.x, y: center.y - height)
        let topLeft = CGPoint(
            x: topCenter.x + cos(angleLeft) * topWidth,
            y: topCenter.y + sin(angleLeft) * topWidth * 0.5
        )
        let topRight = CGPoint(
            x: topCenter.x + cos(angleRight) * topDepth,
            y: topCenter.y + sin(angleRight) * topDepth * 0.5
        )
        let topBack = CGPoint(
            x: topLeft.x + cos(angleRight) * topDepth,
            y: topLeft.y + sin(angleRight) * topDepth * 0.5
        )

        // Bottom vertices (directly below top)
        let bottomCenter = center
        let bottomLeft = CGPoint(x: topLeft.x, y: topLeft.y + height)
        let bottomRight = CGPoint(x: topRight.x, y: topRight.y + height)

        // Draw top face
        path.move(to: topCenter)
        path.addLine(to: topLeft)
        path.addLine(to: topBack)
        path.addLine(to: topRight)
        path.closeSubpath()

        // Draw left face
        path.move(to: topCenter)
        path.addLine(to: topLeft)
        path.addLine(to: bottomLeft)
        path.addLine(to: bottomCenter)
        path.closeSubpath()

        // Draw right face
        path.move(to: topCenter)
        path.addLine(to: topRight)
        path.addLine(to: bottomRight)
        path.addLine(to: bottomCenter)
        path.closeSubpath()

        return path
    }
}

// MARK: - Monument Silhouette

/// Simplified monument silhouette for home screen and icons
struct MonumentSilhouette: View {
    var color: Color = CampfireColors.coral

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            Path { path in
                // Base platform
                path.move(to: CGPoint(x: w * 0.1, y: h * 0.85))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.95))
                path.addLine(to: CGPoint(x: w * 0.9, y: h * 0.85))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.75))
                path.closeSubpath()

                // First tier
                path.move(to: CGPoint(x: w * 0.2, y: h * 0.7))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.78))
                path.addLine(to: CGPoint(x: w * 0.8, y: h * 0.7))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.62))
                path.closeSubpath()

                // Second tier
                path.move(to: CGPoint(x: w * 0.28, y: h * 0.55))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.62))
                path.addLine(to: CGPoint(x: w * 0.72, y: h * 0.55))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.48))
                path.closeSubpath()

                // Third tier
                path.move(to: CGPoint(x: w * 0.35, y: h * 0.4))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.46))
                path.addLine(to: CGPoint(x: w * 0.65, y: h * 0.4))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.34))
                path.closeSubpath()

                // Top tier (smallest)
                path.move(to: CGPoint(x: w * 0.42, y: h * 0.25))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.3))
                path.addLine(to: CGPoint(x: w * 0.58, y: h * 0.25))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.2))
                path.closeSubpath()

                // Peak
                path.move(to: CGPoint(x: w * 0.5, y: h * 0.08))
                path.addLine(to: CGPoint(x: w * 0.46, y: h * 0.18))
                path.addLine(to: CGPoint(x: w * 0.54, y: h * 0.18))
                path.closeSubpath()
            }
            .fill(color)
        }
    }
}

// MARK: - Stacked Monument Shape

/// Multi-layered isometric monument drawn with Canvas
struct StackedMonument: View {
    let activityLevel: Double  // 0.0 to 1.0 - affects glow
    let ttlProgress: Double    // 0.0 to 1.0 - affects dimming (1.0 = expired)

    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let baseY = size.height * 0.8

            // Monument layers (bottom to top)
            let layers: [(width: CGFloat, depth: CGFloat, height: CGFloat, color: Color)] = [
                (70, 70, 15, CampfireColors.stone),
                (55, 55, 20, CampfireColors.stone.opacity(0.95)),
                (45, 45, 18, CampfireColors.dustyRose.opacity(0.7)),
                (35, 35, 22, CampfireColors.peach.opacity(0.85)),
                (25, 25, 15, CampfireColors.coral.opacity(0.9))
            ]

            var currentY = baseY
            let baseOpacity = max(0.4, 1.0 - ttlProgress * 0.6)

            for (index, layer) in layers.enumerated() {
                let yOffset = currentY - CGFloat(index) * 2 // Slight stagger

                // Shadow
                drawIsometricLayer(
                    context: context,
                    centerX: centerX + 4,
                    centerY: yOffset + 4,
                    width: layer.width,
                    depth: layer.depth,
                    height: layer.height,
                    topColor: CampfireColors.shadow.opacity(0.15 * baseOpacity),
                    leftColor: CampfireColors.shadow.opacity(0.1 * baseOpacity),
                    rightColor: CampfireColors.shadow.opacity(0.08 * baseOpacity)
                )

                // Main block
                let layerOpacity = baseOpacity * (1.0 - Double(index) * 0.05)
                drawIsometricLayer(
                    context: context,
                    centerX: centerX,
                    centerY: yOffset,
                    width: layer.width,
                    depth: layer.depth,
                    height: layer.height,
                    topColor: layer.color.opacity(layerOpacity),
                    leftColor: layer.color.opacity(layerOpacity * 0.85),
                    rightColor: layer.color.opacity(layerOpacity * 0.7)
                )

                currentY -= layer.height
            }
        }
    }

    private func drawIsometricLayer(
        context: GraphicsContext,
        centerX: CGFloat,
        centerY: CGFloat,
        width: CGFloat,
        depth: CGFloat,
        height: CGFloat,
        topColor: Color,
        leftColor: Color,
        rightColor: Color
    ) {
        let angleLeft = CGFloat.pi * 7 / 6
        let angleRight = CGFloat.pi * 11 / 6

        // Top face vertices
        let topCenter = CGPoint(x: centerX, y: centerY - height)
        let topLeft = CGPoint(
            x: topCenter.x + cos(angleLeft) * width * 0.5,
            y: topCenter.y + sin(angleLeft) * width * 0.25
        )
        let topRight = CGPoint(
            x: topCenter.x + cos(angleRight) * depth * 0.5,
            y: topCenter.y + sin(angleRight) * depth * 0.25
        )
        let topBack = CGPoint(
            x: topLeft.x + cos(angleRight) * depth * 0.5,
            y: topLeft.y + sin(angleRight) * depth * 0.25
        )

        // Bottom vertices
        let bottomCenter = CGPoint(x: centerX, y: centerY)
        let bottomLeft = CGPoint(x: topLeft.x, y: topLeft.y + height)
        let bottomRight = CGPoint(x: topRight.x, y: topRight.y + height)

        // Draw top face
        var topPath = Path()
        topPath.move(to: topCenter)
        topPath.addLine(to: topLeft)
        topPath.addLine(to: topBack)
        topPath.addLine(to: topRight)
        topPath.closeSubpath()
        context.fill(topPath, with: .color(topColor))

        // Draw left face
        var leftPath = Path()
        leftPath.move(to: topCenter)
        leftPath.addLine(to: topLeft)
        leftPath.addLine(to: bottomLeft)
        leftPath.addLine(to: bottomCenter)
        leftPath.closeSubpath()
        context.fill(leftPath, with: .color(leftColor))

        // Draw right face
        var rightPath = Path()
        rightPath.move(to: topCenter)
        rightPath.addLine(to: topRight)
        rightPath.addLine(to: bottomRight)
        rightPath.addLine(to: bottomCenter)
        rightPath.closeSubpath()
        context.fill(rightPath, with: .color(rightColor))
    }
}

// MARK: - Previews

#Preview("Hexagon") {
    Hexagon()
        .fill(CampfireColors.coral)
        .frame(width: 100, height: 100)
        .padding()
        .background(CampfireColors.cream)
}

#Preview("Monument Silhouette") {
    MonumentSilhouette()
        .frame(width: 120, height: 160)
        .padding()
        .background(CampfireColors.cream)
}

#Preview("Stacked Monument") {
    VStack(spacing: 40) {
        StackedMonument(activityLevel: 1.0, ttlProgress: 0.0)
            .frame(width: 200, height: 200)

        StackedMonument(activityLevel: 0.5, ttlProgress: 0.5)
            .frame(width: 200, height: 200)

        StackedMonument(activityLevel: 0.2, ttlProgress: 0.9)
            .frame(width: 200, height: 200)
    }
    .padding()
    .background(CampfireColors.cream)
}
