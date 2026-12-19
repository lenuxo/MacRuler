import SwiftUI

private struct AboutView: View {
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    private let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
    private let author = URL(string: "https://github.com/lenuxo")!
    private let repository = URL(string: "https://github.com/lenuxo/MacRuler")!

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().scaledToFit().frame(width: 94, height: 94)
                .accessibilityHidden(true)
            Text("MacRuler")
                .font(.system(size: 25, weight: .bold))
                .padding(.top, 3)
            Text(localized("about.description"))
                .foregroundStyle(.secondary)
                .padding(.top, 6)
                .padding(.bottom, 22)

            VStack(spacing: 0) {
                link(localized("about.repo"), "chevron.left.forwardslash.chevron.right", repository)
                Divider().padding(.leading, 44)
                link(localized("about.author"), "person.crop.circle", author)
            }
            .background(.background.opacity(0.65), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.08)))
            .padding(.horizontal, 26)

            Text(verbatim: String(format: localized("about.version"), version, build) + "   ·   © 2026 Duan")
                .font(.caption).foregroundStyle(.secondary)
                .padding(.top, 18)
        }
        .multilineTextAlignment(.center)
        .padding(.top, 22)
        .padding(.bottom, 29)
        .frame(width: 404)
    }

    private func link(_ label: String, _ symbol: String, _ url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 10) {
                Image(systemName: symbol).foregroundStyle(.secondary).frame(width: 19)
                Text(label).fontWeight(.medium).foregroundStyle(.primary)
                Spacer(minLength: 6)
                Text(verbatim: "github.com" + url.path).font(.callout).foregroundStyle(.secondary)
                Image(systemName: "arrow.up.right").font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
            }
            .padding(.horizontal, 15)
            .frame(height: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(url.absoluteString)
    }
}

@MainActor
func makeAboutWindow() -> NSPanel {
    let window = Panel(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView],
                       backing: .buffered, defer: false)
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.isMovableByWindowBackground = true
    window.isReleasedWhenClosed = false
    window.hidesOnDeactivate = false
    window.level = .floating
    window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    refreshAboutWindow(window)
    window.center()
    return window
}

@MainActor
func refreshAboutWindow(_ window: NSPanel) {
    window.title = localized("about.title")
    let content = NSHostingView(rootView: AboutView())
    content.safeAreaRegions = []
    window.contentView = content
    window.setContentSize(content.fittingSize)
}
