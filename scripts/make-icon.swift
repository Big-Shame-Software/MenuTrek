#!/usr/bin/env swift
// Draws MenuTrek's icon: a menu bar strip with one title lit and its menu hanging open below, one row lit in
// marquee yellow, on a cobalt field (Big Shame family "Library and
// Utilities", shelf "Launchers and Menu Bar Utilities"; DECISIONS.md D-0004).
// Writes:
//   Art/MenuTrek.icon/Assets/hero.png   the menu alone, on transparency (Icon Composer layer)
//   docs/images/icon-512.png            the full icon with its background, for the README
// The cobalt background and the dark appearance come from Art/MenuTrek.icon/icon.json; the system makes the
// tinted look. 16 and 32 px previews go to the temporary folder for the small-size check.
// Run from anywhere: swift scripts/make-icon.swift
import AppKit

func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}
let plum = color(0x2A0B1E), cream = color(0xFFF4DE), beige = color(0xEAD2A8), yellow = color(0xFFD43B)
let cobalt = color(0x0057C8), deepCobalt = color(0x00449E), dust = color(0x8A7560)

func draw(_ pixels: Int, withBackground: Bool) -> Data {
    let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    context.translateBy(x: 0, y: 1024)
    context.scaleBy(x: 1, y: -1)   // top-down from here on
    let small = pixels <= 64
    let line: CGFloat = small ? 36 : 18

    func box(_ rect: CGRect, radius: CGFloat, fill: CGColor, width: CGFloat = line) {
        let p = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        context.addPath(p); context.setFillColor(fill); context.fillPath()
        context.addPath(p); context.setStrokeColor(plum); context.setLineWidth(width); context.strokePath()
    }

    if withBackground {
        context.saveGState()
        context.addPath(CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                               cornerWidth: 185, cornerHeight: 185, transform: nil))
        context.clip()
        let gradient = CGGradient(colorsSpace: nil, colors: [cobalt, deepCobalt] as CFArray, locations: [0, 1])!
        context.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 100), end: CGPoint(x: 512, y: 924), options: [])
        context.restoreGState()
    }

    // The hero: a menu bar strip (beige) with one menu title lit, and its menu hanging open below (cream card).
    let bar = CGRect(x: 140, y: 170, width: 744, height: 120)
    let card = CGRect(x: 214, y: 290, width: 540, height: 560)
    box(card, radius: 36, fill: cream)
    box(bar, radius: 30, fill: beige)
    // The open menu's title in the bar, lit, with the bar's other titles as plain bars beside it.
    box(CGRect(x: card.minX, y: bar.minY + 26, width: 190, height: 68), radius: 16, fill: yellow, width: small ? 22 : 11)
    context.setFillColor(plum)
    context.fill(CGRect(x: card.minX + 38, y: bar.midY - 11, width: 114, height: 22))
    if !small {
        context.setFillColor(dust)
        context.fill(CGRect(x: card.minX + 240, y: bar.midY - 11, width: 110, height: 22))
        context.fill(CGRect(x: card.minX + 400, y: bar.midY - 11, width: 90, height: 22))
    }

    // Rows: plain bars, and one lit row with its shortcut on the right.
    let rowX = card.minX + 60, rowWidth = card.width - 120
    let rows: [CGFloat] = small ? [420, 590, 750] : [390, 480, 590, 700, 785]
    let lit = small ? 1 : 2
    for (i, y) in rows.enumerated() {
        if i == lit {
            box(CGRect(x: card.minX + 28, y: y - 48, width: card.width - 56, height: 96), radius: 20, fill: yellow,
                width: small ? 24 : 12)
            context.setFillColor(plum)
            context.fill(CGRect(x: rowX, y: y - 12, width: rowWidth * 0.55, height: 24))
            if !small { context.fill(CGRect(x: rowX + rowWidth - 80, y: y - 12, width: 80, height: 24)) }
        } else {
            context.setFillColor(dust)
            let width = rowWidth * (i % 2 == 0 ? 0.62 : 0.45)
            context.fill(CGRect(x: rowX, y: y - (small ? 18 : 11), width: width, height: small ? 36 : 22))
        }
    }

    if !small {
        // One cream highlight, top left of the bar.
        context.setStrokeColor(cream); context.setLineWidth(11); context.setLineCap(.round)
        context.move(to: CGPoint(x: bar.minX + 20, y: bar.minY + 86))
        context.addLine(to: CGPoint(x: bar.minX + 20, y: bar.minY + 50))
        context.addQuadCurve(to: CGPoint(x: bar.minX + 56, y: bar.minY + 18), control: CGPoint(x: bar.minX + 20, y: bar.minY + 18))
        context.addLine(to: CGPoint(x: bar.minX + 150, y: bar.minY + 18))
        context.strokePath()
    }
    return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
}

let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let fm = FileManager.default
let iconAssets = root.appending(path: "Art/MenuTrek.icon/Assets")
let docs = root.appending(path: "docs/images")
for folder in [iconAssets, docs] { try fm.createDirectory(at: folder, withIntermediateDirectories: true) }
try draw(1024, withBackground: false).write(to: iconAssets.appending(path: "hero.png"))
try draw(512, withBackground: true).write(to: docs.appending(path: "icon-512.png"))
for size in [16, 32] {
    try draw(size, withBackground: true).write(to: URL(filePath: NSTemporaryDirectory()).appending(path: "MenuTrek-icon-\(size).png"))
}
print("wrote Art/MenuTrek.icon/Assets/hero.png and docs/images/icon-512.png")
