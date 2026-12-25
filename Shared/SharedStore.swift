import Foundation
import SwiftUI
import UIKit

enum PixelPreset: String, CaseIterable, Identifiable {
    case cat = "Mèo"
    case ghost = "Bóng ma"
    case heart = "Trái tim"
    case sparkle = "Sao Y2K"

    var id: String { rawValue }

    var grid: [String] {
        switch self {
        case .cat:
            return [
                ".#.......#.",
                ".##.....##.",
                ".#########.",
                ".##.###.##.",
                ".####.####.",
                "..#######..",
                "...#####...",
                "..#######.#",
                "..########.",
                "..##...##.."
            ]
        case .ghost:
            return [
                "...#####...",
                "..#######..",
                ".#########.",
                ".##.###.##.",
                ".##.###.##.",
                ".#########.",
                ".#########.",
                ".#########.",
                ".##.###.##.",
                ".#...#...#."
            ]
        case .heart:
            return [
                "..##...##..",
                ".####.####.",
                "###########",
                "###########",
                ".#########.",
                "..#######..",
                "...#####...",
                "....###....",
                ".....#....."
            ]
        case .sparkle:
            return [
                ".....#.....",
                ".....#.....",
                "....###....",
                "...#####...",
                "..#######..",
                "###########",
                "..#######..",
                "...#####...",
                "....###....",
                ".....#.....",
                ".....#....."
            ]
        }
    }
}

struct PixelArtShape: Shape {
    let grid: [String]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let rows = grid.count
        let cols = grid.first?.count ?? 1
        guard rows > 0, cols > 0 else { return path }

        let size = min(rect.width / CGFloat(cols), rect.height / CGFloat(rows))
        let xOffset = (rect.width - size * CGFloat(cols)) / 2
        let yOffset = (rect.height - size * CGFloat(rows)) / 2

        for (r, row) in grid.enumerated() {
            for (c, char) in row.enumerated() where char == "#" {
                path.addRect(CGRect(
                    x: xOffset + CGFloat(c) * size,
                    y: yOffset + CGFloat(r) * size,
                    width: size + 0.3,
                    height: size + 0.3
                ))
            }
        }
        return path
    }
}

struct WidgetConfig {
    var useCustomImage: Bool
    var preset: PixelPreset
    var caption: String
    var isPixelSharp: Bool
    var isMonochrome: Bool
    var scale: Double
}

enum SharedStore {
    static var appGroupID: String {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.pixellock.app"
        let baseID = bundleID.hasSuffix(".widget")
            ? String(bundleID.dropLast(".widget".count))
            : bundleID
        return "group.\(baseID)"
    }

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    private static var imageURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent("custom_sticker.png")
    }

    static func saveConfig(_ config: WidgetConfig) {
        defaults.set(config.useCustomImage, forKey: "useCustomImage")
        defaults.set(config.preset.rawValue, forKey: "preset")
        defaults.set(config.caption, forKey: "caption")
        defaults.set(config.isPixelSharp, forKey: "isPixelSharp")
        defaults.set(config.isMonochrome, forKey: "isMonochrome")
        defaults.set(config.scale, forKey: "scale")
    }

    static func loadConfig() -> WidgetConfig {
        let presetRaw = defaults.string(forKey: "preset") ?? PixelPreset.cat.rawValue
        let savedScale = defaults.double(forKey: "scale")
        return WidgetConfig(
            useCustomImage: defaults.bool(forKey: "useCustomImage"),
            preset: PixelPreset(rawValue: presetRaw) ?? .cat,
            caption: defaults.string(forKey: "caption") ?? "",
            isPixelSharp: defaults.object(forKey: "isPixelSharp") as? Bool ?? true,
            isMonochrome: defaults.object(forKey: "isMonochrome") as? Bool ?? true,
            scale: savedScale > 0 ? savedScale : 1.0
        )
    }

    static func saveImage(_ image: UIImage) {
        guard let url = imageURL else { return }
        let resized = resizeImage(image, maxDimension: 450)
        if let data = resized.pngData() {
            try? data.write(to: url, options: .atomic)
        }
    }

    static func loadImage() -> UIImage? {
        guard let url = imageURL,
              let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    private static func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return image }
        let ratio = maxDimension / maxSide
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}