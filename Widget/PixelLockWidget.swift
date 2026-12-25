import WidgetKit
import SwiftUI

struct PixelEntry: TimelineEntry {
    let date: Date
    let config: WidgetConfig
    let customImage: UIImage?
}

struct PixelProvider: TimelineProvider {
    func placeholder(in context: Context) -> PixelEntry {
        PixelEntry(
            date: Date(),
            config: WidgetConfig(
                useCustomImage: false,
                preset: .cat,
                caption: "",
                isPixelSharp: true,
                isMonochrome: true,
                scale: 1.0
            ),
            customImage: nil
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (PixelEntry) -> Void) {
        completion(loadCurrentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PixelEntry>) -> Void) {
        let entry = loadCurrentEntry()
        completion(Timeline(entries: [entry], policy: .never))
    }

    private func loadCurrentEntry() -> PixelEntry {
        PixelEntry(
            date: Date(),
            config: SharedStore.loadConfig(),
            customImage: SharedStore.loadImage()
        )
    }
}

struct PixelLockWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: PixelEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular:
                rectangularView
            case .accessoryCircular:
                stickerView
                    .padding(6)
                    .scaleEffect(entry.config.scale)
            case .accessoryInline:
                let text = entry.config.caption.isEmpty ? entry.config.preset.rawValue : entry.config.caption
                Label(text, systemImage: "sparkles")
            default:
                rectangularView
            }
        }
        .widgetBackgroundCompat()
    }

    @ViewBuilder
    private var rectangularView: some View {
        let text = entry.config.caption.trimmingCharacters(in: .whitespaces)
        if text.isEmpty {
            stickerView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .scaleEffect(entry.config.scale)
        } else {
            HStack(spacing: 8) {
                stickerView
                    .frame(width: 46, height: 46)
                    .scaleEffect(entry.config.scale)
                Text(text)
                    .font(.system(.headline, design: .rounded))
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder
    private var stickerView: some View {
        if entry.config.useCustomImage, let img = entry.customImage {
            Image(uiImage: img)
                .renderingMode(entry.config.isMonochrome ? .template : .original)
                .interpolation(entry.config.isPixelSharp ? .none : .high)
                .resizable()
                .scaledToFit()
        } else {
            PixelArtShape(grid: entry.config.preset.grid)
                .fill(.primary)
        }
    }
}

extension View {
    @ViewBuilder
    func widgetBackgroundCompat() -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(.clear, for: .widget)
        } else {
            self
        }
    }
}

@main
struct PixelLockWidget: Widget {
    let kind = "PixelLockWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PixelProvider()) { entry in
            PixelLockWidgetView(entry: entry)
        }
        .configurationDisplayName("PixelLock Sticker")
        .description("Trang trí Màn hình khóa bằng tranh Pixel Art hoặc sticker PNG.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}