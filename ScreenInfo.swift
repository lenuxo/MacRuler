import SwiftUI

extension DisplayProfile {
    var choiceID: String { "\(name)-\(width)x\(height)" }
    var summary: String { "\(name) · \(width) × \(height)" }
}

struct ScreenInfo {
    let key: String
    let model: String
    let name: String
    let builtIn: Bool
    let logical: CGSize
    let reported: CGSize
    let mirrored: Bool
    let selection: String
    let customWidth: Double

    static func storageKey(_ screen: NSScreen) -> String {
        let id = screen.display
        let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue()
        let identifier = uuid.map { CFUUIDCreateString(nil,$0) as String } ?? String(id)
        return "measurement.\(screen.builtin ? "internal" : "external").\(identifier)"
    }

    init(screen: NSScreen, model: String) {
        key = Self.storageKey(screen)
        self.model = model
        name = screen.localizedName
        builtIn = screen.builtin
        logical = screen.frame.size
        reported = CGDisplayScreenSize(screen.display)
        mirrored = CGDisplayIsInMirrorSet(screen.display) != 0
        customWidth = UserDefaults.standard.double(forKey:key+".width")
        let saved = UserDefaults.standard.string(forKey:key)
        if saved == "custom", Self.valid(customWidth) {
            selection = "custom"
        } else if builtIn, let saved, DisplayCatalog.profiles.contains(where: { $0.choiceID == saved }) {
            selection = saved
        } else {
            selection = "auto"
        }
    }

    static func valid(_ width: Double) -> Bool { (100...3000).contains(width) }
    var detected: DisplayProfile? { DisplayCatalog.lookup(model,builtIn:builtIn) }
    var profile: DisplayProfile? {
        selection == "auto" ? detected : DisplayCatalog.profiles.first { $0.choiceID == selection }
    }
    var width: Double { selection == "custom" ? customWidth : profile?.widthMM ?? reported.width }
    var step: Double { DisplayCatalog.pointsPerMM(logicalWidth:logical.width,physicalWidth:width) }

    func save(_ choice:String, width:Double) {
        let defaults = UserDefaults.standard
        if choice == "auto" {
            defaults.removeObject(forKey:key)
        } else if choice == "custom", Self.valid(width) {
            defaults.set(width,forKey:key+".width")
            defaults.set(choice,forKey:key)
        } else if builtIn, DisplayCatalog.profiles.contains(where: { $0.choiceID == choice }) {
            defaults.set(choice,forKey:key)
        }
    }
}

private struct ScreenInfoView: View {
    let info: ScreenInfo
    let apply: (String,Double) -> Void
    @State private var choice: String
    @State private var input: String

    init(info: ScreenInfo, apply: @escaping (String,Double) -> Void) {
        self.info = info
        self.apply = apply
        _choice = State(initialValue:info.selection)
        _input = State(initialValue:String(format:"%.2f",info.selection == "custom" ? info.customWidth : info.width))
    }

    private var width: Double { Double(input.replacingOccurrences(of:",",with:".")) ?? 0 }
    private var valid: Bool { choice != "custom" || ScreenInfo.valid(width) }

    private func row(_ key:String,_ value:String) -> some View {
        HStack {
            Text(localized(key)).foregroundStyle(.secondary)
            Spacer()
            Text(verbatim:value).monospacedDigit().textSelection(.enabled)
        }
    }

    var body: some View {
        VStack(alignment:.leading,spacing:16) {
            HStack(spacing:12) {
                Image(systemName:info.builtIn ? "laptopcomputer" : "display")
                    .font(.system(size:28)).foregroundStyle(.orange)
                VStack(alignment:.leading,spacing:3) {
                    Text(verbatim:info.name).font(.title2.bold())
                    Text(verbatim:"\(localized(info.builtIn ? "screen.internal" : "screen.external")) · \(info.model)")
                        .foregroundStyle(.secondary)
                }
            }
            VStack(spacing:10) {
                if info.builtIn {
                    row("screen.detected",info.detected?.summary ?? localized("screen.unknown"))
                    if let ppi = info.detected?.ppi { row("screen.density","\(ppi) PPI") }
                }
                row("screen.logical","\(Int(info.logical.width)) × \(Int(info.logical.height)) pt")
                row("screen.reported", info.reported.width > 0 ? String(format:"%.2f × %.2f mm",info.reported.width,info.reported.height) : "—")
            }
            Divider()
            Text(localized("screen.current")).font(.headline)
            VStack(spacing:9) {
                row("screen.source",info.selection == "custom" ? localized("screen.custom") :
                    (info.selection == "auto" ? localized("screen.auto") : localized("screen.manual")) + " · " +
                    (info.profile?.name ?? "macOS"))
                if let p = info.profile {
                    row("screen.panel","\(p.width) × \(p.height) px · " + (p.ppi.map { "\($0) PPI" } ?? localized("display.diagonal")))
                }
                row("screen.width",info.width > 0 ? String(format:"%.2f mm",info.width) : "—")
                row("screen.scale",info.mirrored || info.step <= 0 ? localized("display.error") : String(format:"%.4f pt/mm",info.step))
            }
            .padding(14).background(.quaternary.opacity(0.55),in:RoundedRectangle(cornerRadius:12))
            Picker(localized("screen.choose"),selection:$choice) {
                Text(localized("screen.auto")).tag("auto")
                if info.builtIn {
                    Divider()
                    ForEach(DisplayCatalog.profiles,id:\.choiceID) { p in
                        Text(verbatim:p.summary).tag(p.choiceID)
                    }
                    Divider()
                }
                Text(localized("screen.custom")).tag("custom")
            }.pickerStyle(.menu)
            if choice == "custom" {
                HStack {
                    Text(localized("screen.width"))
                    TextField("mm",text:$input).frame(width:100)
                    Text("mm")
                }
            }
            Text(localized(!valid ? "screen.invalid" : choice == "custom" || !info.builtIn ? "screen.helpWidth" : "screen.help"))
                .font(.callout).foregroundStyle(valid ? Color.secondary : Color.red)
                .fixedSize(horizontal:false,vertical:true)
            HStack {
                Button(localized("screen.reset")) { apply("auto",0) }.disabled(info.selection == "auto" && choice == "auto")
                Spacer()
                Button(localized("screen.apply")) { apply(choice,width) }
                    .keyboardShortcut(.defaultAction).disabled(!valid || (choice == info.selection && (choice != "custom" || width == info.customWidth)))
            }
        }.padding(22).frame(width:464)
    }
}

@MainActor
func presentScreenInfo(_ window:NSPanel, info:ScreenInfo, apply:@escaping (String,Double)->Void) {
    window.title = localized("screen.title")
    let host = NSHostingView(rootView:ScreenInfoView(info:info,apply:apply))
    host.sizingOptions = [.minSize, .maxSize, .intrinsicContentSize]
    window.contentView = host
    window.setContentSize(host.fittingSize)
}
