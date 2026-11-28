import AppKit
import CleanMacCore
import SwiftUI

/// Liquid Glass on macOS 26+, the original flat styling on macOS 14–15.
/// `#if compiler(>=6.2)` keeps older SDKs (no Glass API) building with the flat styling.
extension View {
    @ViewBuilder func glassCard<S: Shape>(_ shape: S, tint: Color? = nil) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            glassEffect(tint.map { .regular.tint($0) } ?? .regular, in: shape)
        } else {
            background(tint ?? Palette.card, in: shape)
        }
        #else
        background(tint ?? Palette.card, in: shape)
        #endif
    }

    func glassCard(_ radius: CGFloat, tint: Color? = nil) -> some View {
        glassCard(RoundedRectangle(cornerRadius: radius, style: .continuous), tint: tint)
    }

    @ViewBuilder func glassButton(prominent: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            if prominent { buttonStyle(.glassProminent) } else { buttonStyle(.glass) }
        } else {
            if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        }
        #else
        if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        #endif
    }

    /// Floating, inset glass panel (sidebar/footer) like macOS 26 system chrome.
    @ViewBuilder func floatingGlass(_ radius: CGFloat, tint: Color, fallback: some ShapeStyle) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            glassEffect(.regular.tint(tint), in: RoundedRectangle(cornerRadius: radius, style: .continuous)).padding(10)
        } else {
            background(fallback)
        }
        #else
        background(fallback)
        #endif
    }
}

extension Dashboard {
    var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 7) {
                Text("ÍT BỪA BỘN. THÊM KHÔNG GIAN.").font(.system(size: 9, weight: .semibold)).tracking(2).foregroundStyle(.secondary)
                Text("Dọn gọn. Nhẹ máy.").font(.system(size: 30, weight: .semibold, design: .rounded))
            }
            Spacer()
            Label("100% CỤC BỘ", systemImage: "checkmark.shield.fill")
                .font(.system(size: 9, weight: .semibold)).tracking(0.8)
                .foregroundStyle(.secondary).padding(10)
                .glassCard(Capsule())
        }
    }

    var scanControls: some View {
        HStack {
            Picker("Chế độ quét", selection: Binding(get: { model.scanMode }, set: { model.setScanMode($0) })) {
                Text("Quét nhanh").tag(ScanMode.quick)
                Text("Quét sâu toàn ổ").tag(ScanMode.deep)
            }
            .pickerStyle(.segmented).frame(width: 310).disabled(model.busy || model.confirmation != nil)
            Spacer()
            if model.scanMode == .deep {
                Button(action: model.openFullDiskAccessSettings) {
                    Label("Full Disk Access", systemImage: "lock.open")
                }
                .help("Mở cài đặt để tự bật quyền cho clean-mac. Không tự thay đổi quyền hệ thống.")
            }
        }
    }

    var overview: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                Label(model.phase == .scanning ? "KẾT QUẢ TẠM · ĐANG QUÉT" : model.hasVisibleResults ? (model.scanMode == .deep ? "DUNG LƯỢNG TỆP ĐÃ GHI NHẬN" : "DUNG LƯỢNG KHỚP QUY TẮC") : "BẮT ĐẦU TỪ MỘT LẦN QUÉT", systemImage: "sparkles")
                    .font(.system(size: 10, weight: .semibold)).tracking(1.3).foregroundStyle(Palette.mint)
                Text(model.hasVisibleResults ? bytesText(model.scanMode == .deep ? model.report.scannedBytes : model.report.bytes) : model.phase == .scanning ? L10n.text("Đang phân tích…") : L10n.text("Một chiếc Mac gọn hơn."))
                    .font(.system(size: model.hasVisibleResults ? 43 : 28, weight: .medium, design: .rounded)).foregroundStyle(.white)
                    .contentTransition(.numericText())
                Text(model.hasVisibleResults ? "\(model.report.items.count) tệp đang hiển thị · \(bytesText(model.report.cleanupBytes)) khớp phạm vi dọn. Dung lượng đã ghi nhận không phải dung lượng rác." : model.scanMode == .deep ? "Duyệt ổ khởi động, cộng cả tệp nhỏ vào thư mục.\nBạn quyết định giữ gì, dọn gì." : "Tìm cache, dữ liệu build và tệp lớn.\nBạn quyết định giữ gì, dọn gì.")
                    .font(.system(size: 12)).foregroundStyle(.white.opacity(0.65)).lineSpacing(4)
                HStack(spacing: 14) {
                    PrimaryActionButton(title: model.hasScanned ? "Quét lại" : model.scanMode == .deep ? "Quét sâu toàn ổ" : "Quét thông minh",
                        symbol: "sparkle.magnifyingglass", enabled: !model.busy, action: model.scan)
                    if model.phase == .scanning {
                        ProgressView().controlSize(.small).tint(Palette.mint)
                        Button("Dừng quét", action: model.cancelScan).buttonStyle(.plain).foregroundStyle(.white)
                    } else {
                        Text("Vào Trash trước, chỉ xóa hẳn khi bạn xác nhận").font(.system(size: 10)).foregroundStyle(.white.opacity(0.5))
                    }
                }
                if let progress = model.progress {
                    Text("\(progress.category.title) · \(progress.visitedFiles) lượt kiểm tra tệp")
                        .font(.system(size: 10, design: .monospaced)).foregroundStyle(.white.opacity(0.7))
                    if let path = progress.currentPath {
                        Text(path).font(.system(size: 9)).foregroundStyle(.white.opacity(0.5)).lineLimit(1).truncationMode(.middle)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let disk = model.disk {
                DiskRing(disk: disk)
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "externaldrive").font(.largeTitle)
                    Text("Chưa đọc được ổ đĩa").font(.caption)
                }
                .foregroundStyle(.white.opacity(0.6)).frame(width: 160).help(model.diskError ?? L10n.text("Đang đọc dung lượng"))
            }
        }
        .padding(27).frame(maxWidth: .infinity, minHeight: 230)
        .background(LinearGradient(colors: [Palette.dark, Color(red: 0.09, green: 0.23, blue: 0.22)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct DiskRing: View {
    let disk: DiskSpace
    var body: some View {
        VStack(spacing: 9) {
            ZStack {
                Circle().stroke(.white.opacity(0.1), lineWidth: 9)
                Circle().trim(from: 0, to: CGFloat(max(0, min(1, Double(disk.available) / Double(disk.total)))))
                    .stroke(Palette.mint, style: StrokeStyle(lineWidth: 9, lineCap: .round)).rotationEffect(.degrees(-90))
                VStack(spacing: 5) {
                    Text(bytesText(disk.available)).font(.system(size: 20, weight: .semibold, design: .rounded))
                    Text("CÒN TRỐNG").font(.system(size: 8, weight: .medium)).tracking(1.5).foregroundStyle(.white.opacity(0.55))
                }.foregroundStyle(.white)
            }.frame(width: 130, height: 130)
            Text("Ổ đĩa Home · \(bytesText(disk.total))").font(.system(size: 9)).foregroundStyle(.white.opacity(0.5))
        }
        .frame(width: 165)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ổ đĩa còn trống \(bytesText(disk.available)) trên tổng \(bytesText(disk.total))")
    }
}

struct ConfirmationView: View {
    let confirmation: CleanupConfirmation
    let onCancel: () -> Void
    let onConfirm: () -> Void
    @State private var acknowledged = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label("Xem lại trước khi dọn", systemImage: "trash").font(.title2.bold())
            Text("\(confirmation.items.count) mục · \(bytesText(confirmation.bytes)) dung lượng logic")
                .font(.headline)
            Text("Đóng ứng dụng liên quan trước khi dọn cache hoặc build. Tệp cũ và tệp lớn vẫn có thể quan trọng.")
                .foregroundStyle(.secondary)
            List(confirmation.items) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack { Text(item.url.lastPathComponent).fontWeight(.medium); Spacer(); Text(bytesText(item.bytes)) }
                    Text(item.url.path).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary).textSelection(.enabled)
                    Text(item.reason).font(.system(size: 10)).foregroundStyle(.secondary)
                }.padding(.vertical, 5)
            }
            Text("Thư mục cache được chuyển nguyên thư mục. Chuyển vào Trash chưa làm tăng dung lượng trống; bấm Dọn sạch Trash sau khi kiểm tra. Trước đó vẫn có thể dùng Finder → Put Back.")
                .font(.callout).foregroundStyle(.secondary)
            Toggle("Tôi đã xem danh sách và chấp nhận chuyển các mục này vào Trash.", isOn: $acknowledged)
                .font(.callout)
            HStack {
                Button("Hủy", action: onCancel).keyboardShortcut(.cancelAction)
                Spacer()
                Button("Chuyển \(confirmation.items.count) mục vào Trash", action: onConfirm)
                    .glassButton(prominent: true).tint(.accentColor).disabled(!acknowledged)
            }
        }
        .padding(26).frame(width: 700, height: 580)
        .interactiveDismissDisabled()
    }
}

/// Slim capsule scroller in the app's mint accent with a faint liquid-glass rim and sheen.
/// Every knob pixel stays ≥7:1 (WCAG AAA) against its background: the body is opaque, the sheen only
/// moves it away from the background, and the rim sits outside the body. The user's "Show scroll bars"
/// preference is kept; only the width and drawing change.
final class GlassScroller: NSScroller {
    var onDark = false { didSet { needsDisplay = true } }
    /// Widens the knob under the pointer so it is easier to grab.
    var hovering = false { didSet { needsDisplay = true } }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect], owner: self))
    }
    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }

    override class var isCompatibleWithOverlayScrollers: Bool { true }
    override class func scrollerWidth(for controlSize: NSControl.ControlSize, scrollerStyle: NSScroller.Style) -> CGFloat { 14 }

    override func draw(_ dirtyRect: NSRect) { drawKnob() }  // no track: the content shows through

    /// The opaque knob body: a 6pt capsule (8pt on hover) centred across the scroller, off the window and panel edges.
    var knobShape: NSRect {
        let knob = rect(for: .knob)
        guard !knob.isEmpty else { return .zero }
        let thickness: CGFloat = hovering ? 8 : 6
        return bounds.height > bounds.width
            ? NSRect(x: bounds.midX - thickness / 2, y: knob.minY + 2, width: thickness, height: max(knob.height - 4, thickness))
            : NSRect(x: knob.minX + 2, y: bounds.midY - thickness / 2, width: max(knob.width - 4, thickness), height: thickness)
    }

    override func drawKnob() {
        let shape = knobShape
        guard !shape.isEmpty else { return }
        let capsule = { (r: NSRect) in NSBezierPath(roundedRect: r, xRadius: min(r.width, r.height) / 2, yRadius: min(r.width, r.height) / 2) }
        let dark = onDark || effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        // Glass rim, outside the body so it never dilutes the knob's contrast.
        let rim = capsule(shape.insetBy(dx: -0.75, dy: -0.75))
        rim.lineWidth = 1.5
        (dark ? NSColor(srgbRed: 0.39, green: 0.91, blue: 0.72, alpha: 0.25) : NSColor.white.withAlphaComponent(0.8)).setStroke()
        rim.stroke()
        // Measured worst pixel incl. sheen (GlassScrollerTests): 7.4:1 light, 11.7:1 dark, 12.8:1 sidebar.
        let body = capsule(shape)
        // Dark: Palette.mint. Light: deep green from the same hue.
        (dark ? NSColor(srgbRed: 0.39, green: 0.91, blue: 0.72, alpha: 1)
              : NSColor(srgbRed: 0.0, green: 0.22, blue: 0.16, alpha: 1)).setFill()
        body.fill()
        NSGraphicsContext.saveGraphicsState()
        body.addClip()
        NSGradient(starting: .white.withAlphaComponent(dark ? 0.35 : 0.08), ending: .white.withAlphaComponent(0))?
            .draw(in: shape, angle: bounds.height > bounds.width ? 0 : 90)
        NSGraphicsContext.restoreGraphicsState()
    }
}

private final class GlassScrollerInstaller: NSView {
    var onDark = false
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let scrollView = enclosingScrollView else { return }
        let scroller = scrollView.verticalScroller as? GlassScroller ?? GlassScroller()
        scroller.onDark = onDark
        guard scrollView.verticalScroller !== scroller else { return }
        scrollView.verticalScroller = scroller
        // Keep the knob clear of rounded glass corners.
        scrollView.scrollerInsets = NSEdgeInsets(top: 14, left: 0, bottom: 14, right: 2)
        scrollView.tile()
    }
}

private struct GlassScrollerStyle: NSViewRepresentable {
    let onDark: Bool
    func makeNSView(context: Context) -> NSView { let view = GlassScrollerInstaller(); view.onDark = onDark; return view }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

extension View {
    /// Apply to the content inside a ScrollView.
    func glassScroller(onDark: Bool = false) -> some View { background(GlassScrollerStyle(onDark: onDark)) }
}
