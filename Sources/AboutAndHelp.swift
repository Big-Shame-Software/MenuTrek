import AppKit
import SwiftUI
import WebKit

/// About MenuTrek. Brand surface (bss-brand §9): the publisher mark unaltered, the rainbow stripe, the version and
/// build, one line about the app, the shelf, and the N©! line.
struct AboutView: View {
    @Environment(\.colorScheme) private var scheme
    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }
    private var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "" }

    var body: some View {
        VStack(spacing: 14) {
            if let url = Bundle.main.url(forResource: "mark", withExtension: "png"), let img = NSImage(contentsOf: url) {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 240)
                    .accessibilityLabel("Big Shame Software")
            }
            ZStack(alignment: .topTrailing) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 96, height: 96)
                    .accessibilityHidden(true)
                Starburst(size: 28).offset(x: 18, y: -6)
            }
            Text("MenuTrek")
                .font(.title.bold())
            Text("Version \(version) (\(build))")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("Type the name of any menu command in the app in front, and it runs.")
                .multilineTextAlignment(.center)
            Text("Filed under: Launchers and Menu Bar Utilities")
                .font(.caption)
                .foregroundStyle(.secondary)
            BSSRainbowStripe()
                .padding(.horizontal, 40)
            VStack(spacing: 2) {
                Text("N©! Big Shame Software 2026")
                    .font(.caption)
                Text("a Big Shame Software app · public domain")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("Licence: the Unlicense")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(28)
        .frame(width: 420)
        .background(BSSBrand.surface(scheme, category: .libraryUtilities))
    }
}

/// Three short rays (magenta, yellow, cyan): the brand's starburst accent beside the icon (styleguide §9).
struct Starburst: View {
    var size: CGFloat = 28

    var body: some View {
        Canvas { ctx, s in
            let rays: [(angle: Double, color: Color)] = [
                (-80, BSSBrand.hotMagenta), (-45, BSSBrand.sunshineYellow), (-10, BSSBrand.aquaCyan),
            ]
            let origin = CGPoint(x: s.width * 0.05, y: s.height * 0.95)
            for ray in rays {
                let a = ray.angle * .pi / 180
                let inner = s.width * 0.35, outer = s.width * 0.95
                var p = Path()
                p.move(to: CGPoint(x: origin.x + cos(a) * inner, y: origin.y + sin(a) * inner))
                p.addLine(to: CGPoint(x: origin.x + cos(a) * outer, y: origin.y + sin(a) * outer))
                ctx.stroke(p, with: .color(ray.color), style: StrokeStyle(lineWidth: s.width * 0.16, lineCap: .round))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Keeps one About window and brings it forward when asked.
@MainActor
enum AboutWindow {
    private static var window: NSWindow?

    static func show() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 420, height: 520),
                             styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = "About MenuTrek"
            w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: AboutView())
            w.center()
            window = w
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

/// MenuTrek Help: the HTML pages in the app's Help folder.
@MainActor
enum HelpWindow {
    private static var window: NSWindow?

    static func show(page: String = "index") {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 680, height: 620),
                             styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
            w.title = "MenuTrek Help"
            w.isReleasedWhenClosed = false
            w.contentView = WKWebView(frame: .zero)
            w.center()
            window = w
        }
        if let web = window?.contentView as? WKWebView, let url = pageURL(page) {
            web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    /// The page in the bundle, whether the build keeps the Help folder or flattens it.
    private static func pageURL(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "html", subdirectory: "Help")
            ?? Bundle.main.url(forResource: name, withExtension: "html")
    }
}
