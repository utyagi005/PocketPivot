#!/usr/bin/env swift

import AppKit
import Foundation

struct BrandPalette {
    let sky = NSColor(calibratedRed: 0.27, green: 0.83, blue: 1.00, alpha: 1.0)
    let indigo = NSColor(calibratedRed: 0.15, green: 0.25, blue: 0.71, alpha: 1.0)
    let midnight = NSColor(calibratedRed: 0.09, green: 0.10, blue: 0.31, alpha: 1.0)
    let berry = NSColor(calibratedRed: 1.00, green: 0.39, blue: 0.56, alpha: 1.0)
    let orange = NSColor(calibratedRed: 1.00, green: 0.68, blue: 0.28, alpha: 1.0)
    let mint = NSColor(calibratedRed: 0.27, green: 0.93, blue: 0.75, alpha: 1.0)
    let lemon = NSColor(calibratedRed: 1.00, green: 0.86, blue: 0.34, alpha: 1.0)
    let violet = NSColor(calibratedRed: 0.73, green: 0.55, blue: 1.00, alpha: 1.0)
    let cream = NSColor(calibratedRed: 0.98, green: 0.98, blue: 1.00, alpha: 1.0)
}

enum IconConcept: String, CaseIterable {
    case orbitBurst = "concept-a-orbit-burst"
    case rescueSmash = "concept-b-rescue-smash"
    case jewelCore = "concept-c-jewel-core"

    var title: String {
        switch self {
        case .orbitBurst: return "Concept A — Orbit Burst"
        case .rescueSmash: return "Concept B — Rescue Smash"
        case .jewelCore: return "Concept C — Jewel Core"
        }
    }
}

let palette = BrandPalette()
let fileManager = FileManager.default
let cwd = URL(fileURLWithPath: fileManager.currentDirectoryPath)
let outputRoot = cwd
    .appendingPathComponent("AppStoreAssets", isDirectory: true)
    .appendingPathComponent("IconSystem", isDirectory: true)
let appIconRoot = cwd
    .appendingPathComponent("Assets.xcassets", isDirectory: true)
    .appendingPathComponent("AppIcon.appiconset", isDirectory: true)

let exportSizes: [(name: String, size: Int)] = [
    ("AppIcon-20@2x.png", 40),
    ("AppIcon-20@3x.png", 60),
    ("AppIcon-29@2x.png", 58),
    ("AppIcon-29@3x.png", 87),
    ("AppIcon-40@2x.png", 80),
    ("AppIcon-40@3x.png", 120),
    ("AppIcon-60@2x.png", 120),
    ("AppIcon-60@3x.png", 180),
    ("AppIcon-20~ipad.png", 20),
    ("AppIcon-20@2x~ipad.png", 40),
    ("AppIcon-29~ipad.png", 29),
    ("AppIcon-29@2x~ipad.png", 58),
    ("AppIcon-40~ipad.png", 40),
    ("AppIcon-40@2x~ipad.png", 80),
    ("AppIcon-76~ipad.png", 76),
    ("AppIcon-76@2x~ipad.png", 152),
    ("AppIcon-83.5@2x~ipad.png", 167),
    ("AppIcon-1024.png", 1024)
]

try fileManager.createDirectory(at: outputRoot, withIntermediateDirectories: true)
try fileManager.createDirectory(at: appIconRoot, withIntermediateDirectories: true)

func degrees(_ value: CGFloat) -> CGFloat { value * .pi / 180.0 }

func roundedRect(_ rect: CGRect, radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
}

func fill(_ path: NSBezierPath, gradient colors: [NSColor], angle: CGFloat) {
    NSGradient(colors: colors)?.draw(in: path, angle: angle)
}

func blend(_ color: NSColor, _ alpha: CGFloat) -> NSColor {
    color.withAlphaComponent(alpha)
}

func lifted(_ color: NSColor, _ amount: CGFloat) -> NSColor {
    color.highlight(withLevel: amount) ?? color
}

func shaded(_ color: NSColor, _ amount: CGFloat) -> NSColor {
    color.shadow(withLevel: amount) ?? color
}

func savePNG(_ image: NSImage, to url: URL) throws {
    let pixelWidth = max(Int(image.size.width.rounded()), 1)
    let pixelHeight = max(Int(image.size.height.rounded()), 1)

    guard
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelWidth,
            pixelsHigh: pixelHeight,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
    else {
        throw NSError(domain: "PocketPivotIcon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create bitmap context"])
    }

    bitmap.size = image.size

    NSGraphicsContext.saveGraphicsState()
    guard let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
        throw NSError(domain: "PocketPivotIcon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create graphics context"])
    }
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    image.draw(in: CGRect(origin: .zero, size: image.size), from: .zero, operation: .copy, fraction: 1.0)
    NSGraphicsContext.restoreGraphicsState()

    guard
        let pngData = bitmap.representation(using: .png, properties: [:])
    else {
        throw NSError(domain: "PocketPivotIcon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to encode PNG"])
    }

    try pngData.write(to: url)
}

func scaled(_ image: NSImage, to size: CGSize) -> NSImage {
    let target = NSImage(size: size)
    target.lockFocus()
    NSGraphicsContext.current?.imageInterpolation = .high
    image.draw(in: CGRect(origin: .zero, size: size))
    target.unlockFocus()
    return target
}

func drawGlow(center: CGPoint, radius: CGFloat, color: NSColor, alpha: CGFloat) {
    let glowRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    let glowPath = NSBezierPath(ovalIn: glowRect)
    fill(glowPath, gradient: [blend(color, alpha), blend(color, 0.0)], angle: 90)
}

func drawBurst(center: CGPoint, inner: CGFloat, outer: CGFloat, points: Int, color: NSColor, alpha: CGFloat) {
    let path = NSBezierPath()
    for index in 0..<(points * 2) {
        let angle = degrees(CGFloat(index) * 180.0 / CGFloat(points))
        let radius = index.isMultiple(of: 2) ? outer : inner
        let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
        if index == 0 {
            path.move(to: point)
        } else {
            path.line(to: point)
        }
    }
    path.close()
    color.withAlphaComponent(alpha).setFill()
    path.fill()
}

func drawSparkle(center: CGPoint, size: CGFloat, color: NSColor) {
    let path = NSBezierPath()
    path.move(to: CGPoint(x: center.x, y: center.y + size))
    path.line(to: CGPoint(x: center.x + size * 0.28, y: center.y + size * 0.28))
    path.line(to: CGPoint(x: center.x + size, y: center.y))
    path.line(to: CGPoint(x: center.x + size * 0.28, y: center.y - size * 0.28))
    path.line(to: CGPoint(x: center.x, y: center.y - size))
    path.line(to: CGPoint(x: center.x - size * 0.28, y: center.y - size * 0.28))
    path.line(to: CGPoint(x: center.x - size, y: center.y))
    path.line(to: CGPoint(x: center.x - size * 0.28, y: center.y + size * 0.28))
    path.close()
    color.setFill()
    path.fill()
}

func drawArrowArc(center: CGPoint, radius: CGFloat, start: CGFloat, end: CGFloat, color: NSColor, lineWidth: CGFloat) {
    let arc = NSBezierPath()
    arc.lineCapStyle = .round
    arc.lineJoinStyle = .round
    arc.lineWidth = lineWidth
    arc.appendArc(withCenter: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
    color.setStroke()
    arc.stroke()

    let angle = degrees(end)
    let tip = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
    let tangent = degrees(end + 90)
    let wing: CGFloat = lineWidth * 1.55

    let arrow = NSBezierPath()
    arrow.move(to: tip)
    arrow.line(to: CGPoint(x: tip.x + cos(tangent + degrees(18)) * wing, y: tip.y + sin(tangent + degrees(18)) * wing))
    arrow.line(to: CGPoint(x: tip.x + cos(tangent - degrees(42)) * wing, y: tip.y + sin(tangent - degrees(42)) * wing))
    arrow.close()
    color.setFill()
    arrow.fill()
}

func drawTile(center: CGPoint, size: CGFloat, rotation: CGFloat, color: NSColor, depth: CGFloat = 1.0, sparkle: Bool = true) {
    let rect = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)

    let transform = NSAffineTransform()
    transform.translateX(by: center.x, yBy: center.y)
    transform.rotate(byRadians: rotation)
    transform.translateX(by: -center.x, yBy: -center.y)

    let shadow = NSShadow()
    shadow.shadowColor = blend(NSColor.black, 0.24 * depth)
    shadow.shadowBlurRadius = 20 * depth
    shadow.shadowOffset = CGSize(width: 0, height: -10 * depth)
    shadow.set()

    transform.concat()
    let base = roundedRect(rect, radius: size * 0.22)
    fill(base, gradient: [blend(.white, 0.95), lifted(color, 0.18), shaded(color, 0.12)], angle: 310)

    let inner = roundedRect(rect.insetBy(dx: size * 0.055, dy: size * 0.055), radius: size * 0.16)
    fill(inner, gradient: [blend(.white, 0.50), blend(color, 0.0)], angle: 110)

    let rim = roundedRect(rect.insetBy(dx: size * 0.01, dy: size * 0.01), radius: size * 0.20)
    rim.lineWidth = size * 0.02
    blend(.white, 0.62).setStroke()
    rim.stroke()

    let gleam = roundedRect(CGRect(x: rect.minX + size * 0.12, y: rect.midY + size * 0.02, width: size * 0.62, height: size * 0.18), radius: size * 0.09)
    fill(gleam, gradient: [blend(.white, 0.78), blend(.white, 0.04)], angle: 270)

    if sparkle {
        drawSparkle(center: CGPoint(x: rect.maxX - size * 0.18, y: rect.maxY - size * 0.16), size: size * 0.09, color: blend(.white, 0.92))
    }

    transform.invert()
    transform.concat()
}

func drawPivotCore(center: CGPoint, radius: CGFloat, ringColor: NSColor, fillColor: NSColor) {
    let shadow = NSShadow()
    shadow.shadowColor = blend(NSColor.black, 0.24)
    shadow.shadowBlurRadius = 26
    shadow.shadowOffset = CGSize(width: 0, height: -10)
    shadow.set()

    let outer = NSBezierPath(ovalIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    fill(outer, gradient: [palette.cream, ringColor, shaded(ringColor, 0.10)], angle: 300)

    let inner = NSBezierPath(ovalIn: CGRect(x: center.x - radius * 0.72, y: center.y - radius * 0.72, width: radius * 1.44, height: radius * 1.44))
    fill(inner, gradient: [blend(.white, 0.92), fillColor, shaded(fillColor, 0.06)], angle: 280)

    let highlight = NSBezierPath(ovalIn: CGRect(x: center.x - radius * 0.48, y: center.y + radius * 0.10, width: radius * 0.82, height: radius * 0.34))
    fill(highlight, gradient: [blend(.white, 0.88), blend(.white, 0.0)], angle: 270)

    drawSparkle(center: CGPoint(x: center.x + radius * 0.22, y: center.y + radius * 0.22), size: radius * 0.16, color: blend(.white, 0.96))
}

func drawBlockGrid(center: CGPoint, blockSize: CGFloat, columns: Int, rows: Int, missing: Set<Int> = [], color: NSColor, rotation: CGFloat) {
    let transform = NSAffineTransform()
    transform.translateX(by: center.x, yBy: center.y)
    transform.rotate(byRadians: rotation)
    transform.translateX(by: -center.x, yBy: -center.y)
    transform.concat()

    let totalWidth = CGFloat(columns) * blockSize
    let totalHeight = CGFloat(rows) * blockSize
    let originX = center.x - totalWidth / 2 + blockSize / 2
    let originY = center.y - totalHeight / 2 + blockSize / 2

    for row in 0..<rows {
        for column in 0..<columns {
            let index = row * columns + column
            guard !missing.contains(index) else { continue }
            let point = CGPoint(x: originX + CGFloat(column) * blockSize, y: originY + CGFloat(row) * blockSize)
            drawTile(center: point, size: blockSize * 0.92, rotation: 0, color: color, depth: 0.9, sparkle: false)
        }
    }

    transform.invert()
    transform.concat()
}

func drawBackground(in rect: CGRect, hotCorner: NSColor, secondary: NSColor) {
    fill(
        roundedRect(rect, radius: 0),
        gradient: [palette.sky, secondary, palette.midnight],
        angle: 305
    )

    drawGlow(center: CGPoint(x: rect.width * 0.80, y: rect.height * 0.83), radius: rect.width * 0.38, color: hotCorner, alpha: 0.36)
    drawGlow(center: CGPoint(x: rect.width * 0.18, y: rect.height * 0.24), radius: rect.width * 0.30, color: palette.mint, alpha: 0.20)
    drawGlow(center: CGPoint(x: rect.width * 0.62, y: rect.height * 0.28), radius: rect.width * 0.32, color: palette.orange, alpha: 0.18)

    let vignette = roundedRect(rect, radius: 0)
    fill(vignette, gradient: [blend(.clear, 0.0), blend(palette.midnight, 0.32)], angle: 270)
}

func renderConcept(_ concept: IconConcept, size: CGFloat = 1024) -> NSImage {
    let image = NSImage(size: CGSize(width: size, height: size))
    image.lockFocusFlipped(false)

    let rect = CGRect(origin: .zero, size: CGSize(width: size, height: size))

    switch concept {
    case .orbitBurst:
        drawBackground(in: rect, hotCorner: palette.berry, secondary: palette.indigo)
        drawBurst(center: CGPoint(x: size * 0.5, y: size * 0.56), inner: size * 0.11, outer: size * 0.27, points: 14, color: blend(palette.lemon, 0.34), alpha: 1)
        drawGlow(center: CGPoint(x: size * 0.5, y: size * 0.52), radius: size * 0.24, color: palette.lemon, alpha: 0.20)
        drawTile(center: CGPoint(x: size * 0.34, y: size * 0.59), size: size * 0.24, rotation: degrees(-20), color: palette.berry)
        drawTile(center: CGPoint(x: size * 0.50, y: size * 0.74), size: size * 0.22, rotation: degrees(12), color: palette.orange)
        drawTile(center: CGPoint(x: size * 0.67, y: size * 0.57), size: size * 0.24, rotation: degrees(20), color: palette.mint)
        drawTile(center: CGPoint(x: size * 0.50, y: size * 0.38), size: size * 0.21, rotation: degrees(-8), color: palette.violet)
        drawPivotCore(center: CGPoint(x: size * 0.5, y: size * 0.56), radius: size * 0.14, ringColor: palette.lemon, fillColor: palette.orange)
        drawArrowArc(center: CGPoint(x: size * 0.5, y: size * 0.56), radius: size * 0.31, start: 210, end: 32, color: blend(.white, 0.90), lineWidth: size * 0.032)
        drawSparkle(center: CGPoint(x: size * 0.79, y: size * 0.74), size: size * 0.05, color: blend(.white, 0.96))
        drawSparkle(center: CGPoint(x: size * 0.22, y: size * 0.29), size: size * 0.035, color: blend(.white, 0.84))

    case .rescueSmash:
        drawBackground(in: rect, hotCorner: palette.orange, secondary: palette.indigo)
        drawGlow(center: CGPoint(x: size * 0.72, y: size * 0.70), radius: size * 0.28, color: palette.lemon, alpha: 0.28)
        drawBlockGrid(center: CGPoint(x: size * 0.68, y: size * 0.58), blockSize: size * 0.14, columns: 3, rows: 3, missing: [1, 4], color: NSColor(calibratedRed: 0.27, green: 0.52, blue: 0.98, alpha: 1.0), rotation: degrees(10))
        drawBurst(center: CGPoint(x: size * 0.53, y: size * 0.53), inner: size * 0.08, outer: size * 0.20, points: 12, color: blend(palette.lemon, 0.44), alpha: 1)
        drawTile(center: CGPoint(x: size * 0.34, y: size * 0.63), size: size * 0.23, rotation: degrees(-18), color: palette.berry)
        drawTile(center: CGPoint(x: size * 0.46, y: size * 0.50), size: size * 0.23, rotation: degrees(-18), color: palette.orange)
        drawTile(center: CGPoint(x: size * 0.58, y: size * 0.37), size: size * 0.23, rotation: degrees(-18), color: palette.mint)
        drawArrowArc(center: CGPoint(x: size * 0.36, y: size * 0.31), radius: size * 0.24, start: 130, end: 335, color: blend(.white, 0.92), lineWidth: size * 0.028)
        drawSparkle(center: CGPoint(x: size * 0.79, y: size * 0.33), size: size * 0.05, color: blend(.white, 0.98))
        drawSparkle(center: CGPoint(x: size * 0.18, y: size * 0.76), size: size * 0.038, color: blend(.white, 0.90))

    case .jewelCore:
        drawBackground(in: rect, hotCorner: palette.violet, secondary: palette.indigo)
        drawGlow(center: CGPoint(x: size * 0.50, y: size * 0.54), radius: size * 0.34, color: palette.berry, alpha: 0.18)
        drawTile(center: CGPoint(x: size * 0.37, y: size * 0.66), size: size * 0.22, rotation: degrees(-8), color: palette.berry)
        drawTile(center: CGPoint(x: size * 0.63, y: size * 0.66), size: size * 0.22, rotation: degrees(8), color: palette.orange)
        drawTile(center: CGPoint(x: size * 0.37, y: size * 0.41), size: size * 0.22, rotation: degrees(8), color: palette.mint)
        drawTile(center: CGPoint(x: size * 0.63, y: size * 0.41), size: size * 0.22, rotation: degrees(-8), color: palette.violet)
        drawPivotCore(center: CGPoint(x: size * 0.50, y: size * 0.54), radius: size * 0.16, ringColor: palette.lemon, fillColor: palette.orange)
        drawArrowArc(center: CGPoint(x: size * 0.50, y: size * 0.54), radius: size * 0.33, start: 198, end: 18, color: blend(.white, 0.90), lineWidth: size * 0.03)
        drawBurst(center: CGPoint(x: size * 0.50, y: size * 0.54), inner: size * 0.09, outer: size * 0.22, points: 10, color: blend(palette.lemon, 0.20), alpha: 1)
        drawSparkle(center: CGPoint(x: size * 0.21, y: size * 0.26), size: size * 0.04, color: blend(.white, 0.86))
        drawSparkle(center: CGPoint(x: size * 0.78, y: size * 0.79), size: size * 0.05, color: blend(.white, 0.96))
    }

    image.unlockFocus()
    return image
}

func renderConceptBoard(images: [(IconConcept, NSImage)]) -> NSImage {
    let width: CGFloat = 1800
    let height: CGFloat = 1180
    let board = NSImage(size: CGSize(width: width, height: height))
    board.lockFocusFlipped(false)

    let background = roundedRect(CGRect(x: 0, y: 0, width: width, height: height), radius: 0)
    fill(background, gradient: [palette.cream, blend(palette.sky, 0.30), blend(palette.indigo, 0.85)], angle: 300)

    let titleAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 44, weight: .heavy),
        .foregroundColor: palette.midnight
    ]
    let subtitleAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 22, weight: .medium),
        .foregroundColor: blend(palette.midnight, 0.72)
    ]

    NSAttributedString(string: "Pocket Pivot App Icon Concepts", attributes: titleAttributes)
        .draw(at: CGPoint(x: 72, y: height - 98))
    NSAttributedString(string: "Built for App Store readability, candy-bright contrast, and one-more-run energy.", attributes: subtitleAttributes)
        .draw(at: CGPoint(x: 74, y: height - 136))

    let cardWidth: CGFloat = 520
    let cardHeight: CGFloat = 820
    let y: CGFloat = 170

    for (index, pair) in images.enumerated() {
        let x = 62 + CGFloat(index) * 560
        let cardRect = CGRect(x: x, y: y, width: cardWidth, height: cardHeight)
        let card = roundedRect(cardRect, radius: 42)
        fill(card, gradient: [blend(.white, 0.92), blend(palette.cream, 0.88), blend(palette.sky, 0.18)], angle: 270)
        let stroke = roundedRect(cardRect.insetBy(dx: 1, dy: 1), radius: 41)
        stroke.lineWidth = 2
        blend(.white, 0.74).setStroke()
        stroke.stroke()

        let iconRect = CGRect(x: x + 58, y: y + 192, width: 404, height: 404)
        pair.1.draw(in: iconRect)
        scaled(pair.1, to: CGSize(width: 104, height: 104)).draw(in: CGRect(x: x + 92, y: y + 62, width: 104, height: 104))
        scaled(pair.1, to: CGSize(width: 76, height: 76)).draw(in: CGRect(x: x + 224, y: y + 76, width: 76, height: 76))
        scaled(pair.1, to: CGSize(width: 40, height: 40)).draw(in: CGRect(x: x + 334, y: y + 94, width: 40, height: 40))

        let headingAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 26, weight: .bold),
            .foregroundColor: palette.midnight
        ]
        let captionAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 18, weight: .medium),
            .foregroundColor: blend(palette.midnight, 0.72)
        ]
        NSAttributedString(string: pair.0.title, attributes: headingAttributes)
            .draw(at: CGPoint(x: x + 34, y: y + 734))

        let caption: String
        switch pair.0 {
        case .orbitBurst:
            caption = "Rotation is obvious instantly.\nStrong center, strong glow, strong toy-factor."
        case .rescueSmash:
            caption = "Best for urgency and action.\nReads like a puzzle rescue in one glance."
        case .jewelCore:
            caption = "Most premium and timeless.\nClose-up luxury candy feel at tiny sizes."
        }
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 4
        NSAttributedString(
            string: caption,
            attributes: captionAttributes.merging([.paragraphStyle: paragraph]) { $1 }
        ).draw(in: CGRect(x: x + 34, y: y + 620, width: 438, height: 90))
    }

    board.unlockFocus()
    return board
}

let conceptImages = IconConcept.allCases.map { concept in
    (concept, renderConcept(concept))
}

for (concept, image) in conceptImages {
    try savePNG(image, to: outputRoot.appendingPathComponent("\(concept.rawValue).png"))
}

let conceptBoard = renderConceptBoard(images: conceptImages)
try savePNG(conceptBoard, to: outputRoot.appendingPathComponent("pocket-pivot-icon-concepts-board.png"))

let finalImage = renderConcept(.orbitBurst)
try savePNG(finalImage, to: outputRoot.appendingPathComponent("pocket-pivot-final-icon-1024.png"))

let previewStrip = NSImage(size: CGSize(width: 1460, height: 540))
previewStrip.lockFocusFlipped(false)
let stripRect = CGRect(x: 0, y: 0, width: 1460, height: 540)
fill(roundedRect(stripRect, radius: 0), gradient: [palette.cream, blend(palette.sky, 0.24), blend(palette.indigo, 0.65)], angle: 300)
finalImage.draw(in: CGRect(x: 70, y: 80, width: 380, height: 380))
scaled(finalImage, to: CGSize(width: 180, height: 180)).draw(in: CGRect(x: 560, y: 190, width: 180, height: 180))
scaled(finalImage, to: CGSize(width: 120, height: 120)).draw(in: CGRect(x: 808, y: 220, width: 120, height: 120))
scaled(finalImage, to: CGSize(width: 76, height: 76)).draw(in: CGRect(x: 1000, y: 242, width: 76, height: 76))
scaled(finalImage, to: CGSize(width: 40, height: 40)).draw(in: CGRect(x: 1138, y: 260, width: 40, height: 40))
let previewTitleAttributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 36, weight: .heavy),
    .foregroundColor: palette.midnight
]
let previewBodyAttributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 20, weight: .medium),
    .foregroundColor: blend(palette.midnight, 0.72)
]
NSAttributedString(string: "Final Icon Readability Strip", attributes: previewTitleAttributes).draw(at: CGPoint(x: 520, y: 404))
NSAttributedString(string: "1024   180   120   76   40", attributes: previewBodyAttributes).draw(at: CGPoint(x: 560, y: 162))
previewStrip.unlockFocus()
try savePNG(previewStrip, to: outputRoot.appendingPathComponent("pocket-pivot-final-icon-readability-strip.png"))

let lockup = NSImage(size: CGSize(width: 1800, height: 840))
lockup.lockFocusFlipped(false)
let lockupRect = CGRect(x: 0, y: 0, width: 1800, height: 840)
fill(roundedRect(lockupRect, radius: 0), gradient: [palette.cream, blend(palette.sky, 0.30), blend(palette.indigo, 0.82)], angle: 305)
finalImage.draw(in: CGRect(x: 120, y: 180, width: 480, height: 480))
let wordmarkFont = NSFont(name: "Avenir Next Heavy", size: 138) ?? NSFont.systemFont(ofSize: 138, weight: .heavy)
let subFont = NSFont(name: "Avenir Next Demi Bold", size: 34) ?? NSFont.systemFont(ofSize: 34, weight: .semibold)
let headlineAttributes: [NSAttributedString.Key: Any] = [
    .font: wordmarkFont,
    .foregroundColor: palette.midnight
]
let lineAttributes: [NSAttributedString.Key: Any] = [
    .font: subFont,
    .foregroundColor: blend(palette.midnight, 0.68)
]
NSAttributedString(string: "Pocket Pivot", attributes: headlineAttributes).draw(at: CGPoint(x: 690, y: 434))
NSAttributedString(string: "Bright puzzle runs with pivot-powered rescue moments", attributes: lineAttributes).draw(at: CGPoint(x: 698, y: 380))

let pill = roundedRect(CGRect(x: 698, y: 286, width: 498, height: 78), radius: 39)
fill(pill, gradient: [blend(.white, 0.92), blend(palette.lemon, 0.72)], angle: 290)
NSAttributedString(
    string: "Candy-bright puzzle identity",
    attributes: [
        .font: NSFont.systemFont(ofSize: 30, weight: .heavy),
        .foregroundColor: palette.midnight
    ]
).draw(at: CGPoint(x: 738, y: 309))
lockup.unlockFocus()
try savePNG(lockup, to: outputRoot.appendingPathComponent("pocket-pivot-brand-lockup.png"))

for export in exportSizes {
    let scaledImage = scaled(finalImage, to: CGSize(width: export.size, height: export.size))
    try savePNG(scaledImage, to: appIconRoot.appendingPathComponent(export.name))
}

print("Generated concept board, final icon, and AppIcon exports in:")
print(outputRoot.path)
print(appIconRoot.path)
