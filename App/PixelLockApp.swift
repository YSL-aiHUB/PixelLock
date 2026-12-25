import SwiftUI
import PhotosUI
import WidgetKit

@main
struct PixelLockApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var useCustomImage = false
    @State private var selectedPreset: PixelPreset = .cat
    @State private var caption = ""
    @State private var isPixelSharp = true
    @State private var isMonochrome = true
    @State private var scale: Double = 1.0

    @State private var pickerItem: PhotosPickerItem?
    @State private var customUIImage: UIImage?
    @State private var showSavedToast = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Xem trước ô chữ nhật dưới đồng hồ") {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.black.opacity(0.85))
                            .frame(height: 92)

                        previewContent
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(maxWidth: 220, maxHeight: 86)
                            .clipped()
                    }
                    .listRowBackground(Color.clear)
                }

                Section("Nguồn hình trang trí") {
                    Picker("Chế độ", selection: $useCustomImage) {
                        Text("Pixel có sẵn").tag(false)
                        Text("Ảnh PNG của bạn").tag(true)
                    }
                    .pickerStyle(.segmented)

                    if !useCustomImage {
                        Picker("Chọn hình", selection: $selectedPreset) {
                            ForEach(PixelPreset.allCases) { item in
                                Text(item.rawValue).tag(item)
                            }
                        }
                    } else {
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label(
                                customUIImage == nil ? "Chọn ảnh PNG tách nền" : "Đổi ảnh khác",
                                systemImage: "photo.on.rectangle"
                            )
                        }
                        Toggle("Giữ nét Pixel (không làm mờ)", isOn: $isPixelSharp)
                        Toggle("Nét đơn sắc (hợp sticker viền mảnh)", isOn: $isMonochrome)
                    }
                }

                Section("Tùy chỉnh hiển thị") {
                    TextField("Chữ kèm theo (để trống để hình to nhất)", text: $caption)
                    VStack(alignment: .leading) {
                        Text("Độ phóng to: \(Int(scale * 100))%")
                            .font(.subheadline)
                        Slider(value: $scale, in: 0.6...1.4, step: 0.05)
                    }
                }

                Section {
                    Button(action: applyToWidget) {
                        HStack {
                            Spacer()
                            Label("Áp dụng lên Màn hình khóa", systemImage: "sparkles")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                } footer: {
                    if showSavedToast {
                        Text("Đã cập nhật widget! Ra Màn hình khóa để xem kết quả.")
                            .foregroundStyle(.green)
                    }
                }
            }
            .navigationTitle("PixelLock")
            .onAppear(perform: loadSavedState)
            .onChange(of: pickerItem) { newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await MainActor.run {
                            customUIImage = image
                            useCustomImage = true
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var previewContent: some View {
        if caption.trimmingCharacters(in: .whitespaces).isEmpty {
            stickerView
                .scaleEffect(scale)
        } else {
            HStack(spacing: 10) {
                stickerView
                    .frame(width: 54, height: 54)
                    .scaleEffect(scale)
                Text(caption)
                    .font(.system(.callout, design: .rounded).weight(.semibold))
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder
    private var stickerView: some View {
        if useCustomImage, let img = customUIImage {
            Image(uiImage: img)
                .renderingMode(isMonochrome ? .template : .original)
                .interpolation(isPixelSharp ? .none : .high)
                .resizable()
                .scaledToFit()
        } else {
            PixelArtShape(grid: selectedPreset.grid)
                .fill(.primary)
        }
    }

    private func loadSavedState() {
        let cfg = SharedStore.loadConfig()
        useCustomImage = cfg.useCustomImage
        selectedPreset = cfg.preset
        caption = cfg.caption
        isPixelSharp = cfg.isPixelSharp
        isMonochrome = cfg.isMonochrome
        scale = cfg.scale
        customUIImage = SharedStore.loadImage()
    }

    private func applyToWidget() {
        let cfg = WidgetConfig(
            useCustomImage: useCustomImage,
            preset: selectedPreset,
            caption: caption,
            isPixelSharp: isPixelSharp,
            isMonochrome: isMonochrome,
            scale: scale
        )
        SharedStore.saveConfig(cfg)
        if let img = customUIImage {
            SharedStore.saveImage(img)
        }
        WidgetCenter.shared.reloadAllTimelines()
        showSavedToast = true
    }
}