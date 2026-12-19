import AppKit

extension NSScreen {
    var display: CGDirectDisplayID {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as! UInt32
    }
    var builtin: Bool { CGDisplayIsBuiltin(display) != 0 }
}

final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        if isKeyWindow, event.type == .keyDown, modifiers == .command,
           event.charactersIgnoringModifiers?.lowercased() == "q" {
            NSApp.terminate(self)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}

final class UnitButton: NSButton {
    private var hoverArea: NSTrackingArea?
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea { removeTrackingArea(hoverArea) }
        let area = NSTrackingArea(rect:.zero,options:[.activeAlways,.mouseEnteredAndExited,.inVisibleRect],owner:self,userInfo:nil)
        addTrackingArea(area)
        hoverArea = area
        if let window { highlightUnit(bounds.contains(convert(window.mouseLocationOutsideOfEventStream,from:nil))) }
    }
    private func highlightUnit(_ on: Bool) {
        contentTintColor = on ? .systemOrange : .secondaryLabelColor
        layer?.backgroundColor = (on ? NSColor.systemOrange.withAlphaComponent(0.16)
                                    : NSColor.systemGray.withAlphaComponent(0.12)).cgColor
    }
    override func mouseEntered(with event:NSEvent) { highlightUnit(true) }
    override func mouseExited(with event:NSEvent) { highlightUnit(false) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: .pointingHand)
    }
}

final class ScaleView: NSView {
    let unitButton = UnitButton()
    func layoutUnitButton() {
        unitButton.isHidden = length == 0
        unitButton.title = inch ? "in" : "mm"
        unitButton.toolTip = inch ? localized("unit.mm") : localized("unit.inch")
        let zero = point(edge,47)
        // Keep the hit area stable when switching units on compact displays.
        let beside = vertical || step * 10 >= 44
        unitButton.frame = NSRect(x: beside ? zero.x + 6 : zero.x - 14,
                                  y: beside ? zero.y - 10 : zero.y + 9,
                                  width: 28, height: 20)
    }
    var vertical = false
    var inch = false
    var step: CGFloat = 1
    var length: CGFloat = 200
    var mark: CGFloat = 100
    var measuring = false
    var turn: (CGPoint, CGPoint, CGPoint) -> Void = { _,_,_ in }
    var endTurn: () -> Void = {}
    var toggleOrientation: () -> Void = {}
    private var pressedHandle: Int?
    var activeHandle: Int?
    var snapped = false
    private var startPointer = CGPoint.zero
    var handles: [CGPoint] {
        let span = vertical ? bounds.height : bounds.width
        let depth = (vertical ? bounds.width : bounds.height) - 23
        return [point(23,depth),point(span-23,depth)]
    }
    func handleRect(_ center: CGPoint) -> CGRect {
        CGRect(x:center.x-17,y:center.y-17,width:34,height:34)
    }
    private var hoveredHandle: Int? {
        didSet { if hoveredHandle != oldValue { needsDisplay = true } }
    }
    private var resizeRects: [CGRect] {
        let corner = handleRect(handles[1])
        let axis: CGRectEdge = vertical ? .minXEdge : .minYEdge
        let (before, rest) = grip.divided(atDistance:vertical ? corner.minX : corner.minY,from:axis)
        let (middle, after) = rest.divided(atDistance:vertical ? corner.width : corner.height,from:axis)
        let outer = middle.divided(atDistance:vertical ? bounds.maxY-corner.maxY : bounds.maxX-corner.maxX,from:vertical ? .maxYEdge : .maxXEdge).slice
        return [before,outer,after]
    }
    private var hoverRects: [CGRect] { handles.map(handleRect) + resizeRects }
    private var handleAreas: [NSTrackingArea] = []
    private static let rotationCursor: NSCursor = {
        let image = NSImage(size:NSSize(width:28,height:28),flipped:true) { _ in
            let arc = NSBezierPath()
            arc.move(to:CGPoint(x:5,y:18))
            arc.curve(to:CGPoint(x:23,y:18),controlPoint1:CGPoint(x:7,y:4),controlPoint2:CGPoint(x:21,y:4))
            for sign: CGFloat in [-1,1] {
                arc.move(to:CGPoint(x:14+sign*4,y:15))
                arc.line(to:CGPoint(x:14+sign*9,y:18))
                arc.line(to:CGPoint(x:14+sign*11,y:12.5))
            }
            arc.lineCapStyle = .round
            arc.lineJoinStyle = .round
            NSColor.white.setStroke()
            arc.lineWidth = 4.5
            arc.stroke()
            NSColor.black.setStroke()
            arc.lineWidth = 2
            arc.stroke()
            return true
        }
        return NSCursor(image:image,hotSpot:CGPoint(x:14,y:14))
    }()
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        handleAreas.forEach { removeTrackingArea($0) }
        handleAreas = []
        guard length > 0 else { hoveredHandle = nil; return }
        for rect in hoverRects {
            let area = NSTrackingArea(rect:rect,options:[.activeAlways,.mouseEnteredAndExited],owner:self,userInfo:nil)
            addTrackingArea(area)
            handleAreas.append(area)
        }
        if let window {
            let p = convert(window.mouseLocationOutsideOfEventStream,from:nil)
            hoveredHandle = hoverRects.firstIndex { $0.contains(p) }
        }
    }
    override func mouseEntered(with event:NSEvent) {
        hoveredHandle = handleAreas.firstIndex { $0 === event.trackingArea }
    }
    override func mouseExited(with event:NSEvent) {
        if let i = hoveredHandle, handleAreas[i] === event.trackingArea { hoveredHandle = nil }
    }
    private func drawHandles() {
        for (index,center) in handles.enumerated() {
            let active = activeHandle == index
            let hover = activeHandle == nil && hoveredHandle == index
            let color: NSColor = active && snapped ? .systemGreen : .systemOrange
            func dot(_ radius: CGFloat, _ fill: NSColor) {
                fill.setFill()
                NSBezierPath(ovalIn:CGRect(x:center.x-radius,y:center.y-radius,width:radius*2,height:radius*2)).fill()
            }
            if active || hover {
                dot(11,color.withAlphaComponent(0.16))
                dot(5,color)
            } else {
                dot(4,.tertiaryLabelColor)
            }
        }
    }
    var resize: (CGFloat) -> Void = { _ in }
    var finishResize: () -> Void = {}
    private var dragStart: (axis: CGFloat, length: CGFloat)?
    var resizing: Bool { dragStart != nil }
    var grip: NSRect {
        vertical ? NSRect(x:0,y:bounds.height-20,width:bounds.width,height:20)
                 : NSRect(x:bounds.width-20,y:0,width:20,height:bounds.height)
    }
    var update: () -> Void = {}
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    func point(_ a: CGFloat,_ b: CGFloat) -> CGPoint {
        vertical ? CGPoint(x:b,y:a) : CGPoint(x:a,y:b)
    }
    let edge: CGFloat = 24
    let tickDepth: CGFloat = 31
    var measurementRect: NSRect {
        let span = length * step + 2
        return NSRect(origin:point(edge-1,0),size:vertical
            ? NSSize(width:tickDepth,height:span)
            : NSSize(width:span,height:tickDepth))
    }
    var cursorPosition: CGFloat { edge + mark * step }
    override func draw(_ dirtyRect: NSRect) {
        let dark = effectiveAppearance.bestMatch(from:[.darkAqua,.aqua]) == .darkAqua
        let ink = NSColor.labelColor
        let accent = dark ? NSColor.systemOrange : NSColor(red:0.87,green:0.29,blue:0.025,alpha:1)
        let body = NSBezierPath(roundedRect:bounds,xRadius:22,yRadius:22)
        NSColor(white:dark ? 0.135 : 0.982,alpha:1).setFill()
        body.fill()
        body.addClip()
        NSColor.separatorColor.setStroke()
        body.stroke()
        guard length > 0 else { return }
        func bar(_ a:CGFloat,_ b:CGFloat,_ w:CGFloat,_ h:CGFloat,_ color:NSColor) {
            color.setFill()
            NSRect(origin:point(a,b),size:vertical ? NSSize(width:h,height:w) : NSSize(width:w,height:h)).fill()
        }
        let unit: CGFloat = inch ? 25.4/16 : 1
        let divisions = inch ? 16 : 10
        let orange = dark ? NSColor.systemOrange : NSColor(red:1,green:0.42,blue:0.055,alpha:1)
        if mark > 0 {
            let span = mark * step
            let rect = NSRect(origin:point(edge,0),size:vertical
                ? NSSize(width:38,height:span) : NSSize(width:span,height:38))
            NSGradient(starting:orange.withAlphaComponent(dark ? 0.32 : 0.22),
                       ending:orange.withAlphaComponent(0))?.draw(in:rect,angle:vertical ? 0 : 90)
            bar(edge,0,span,2,orange)
        }
        for i in 0...Int((length/unit).rounded(.down)) {
            let x = edge + CGFloat(i)*unit*step
            let major = i % divisions == 0
            let half = i % (divisions/2) == 0
            let h: CGFloat = major ? tickDepth : half ? 22 : (inch && i%4 == 0 ? 16 : 11)
            let width: CGFloat = major ? 1.5 : 1
            let selected = x <= cursorPosition
            let tick = selected ? accent : ink
            bar(x-width/2,0,width,h,tick.withAlphaComponent(major ? 1 : half ? 0.8 : 0.62))
            if major {
                let number = String(inch ? i/16 : i)
                let attrs:[NSAttributedString.Key:Any] = [.font:NSFont.monospacedDigitSystemFont(ofSize:14,weight:.semibold),.foregroundColor:selected ? accent : ink]
                let size = number.size(withAttributes:attrs)
                let p = point(x,47)
                number.draw(at:NSPoint(x:p.x-size.width/2,y:p.y-size.height/2),withAttributes:attrs)

            }
        }
        drawHandles()
        let handle = NSRect(x:grip.midX-(vertical ? 16 : 2),y:grip.midY-(vertical ? 2 : 16),
                            width:vertical ? 32 : 4,height:vertical ? 4 : 32)
        let hot = resizing || (activeHandle == nil && (hoveredHandle ?? -1) >= handles.count)
        if hot {
            NSColor.systemOrange.withAlphaComponent(0.16).setFill()
            NSBezierPath(roundedRect:handle.insetBy(dx:-5,dy:-5),xRadius:7,yRadius:7).fill()
        }
        (hot ? NSColor.systemOrange : NSColor.tertiaryLabelColor).setFill()
        NSBezierPath(roundedRect:handle,xRadius:2,yRadius:2).fill()
        if inch || Int(length) % 10 != 0 { bar(edge+length*step-0.75,0,1.5,tickDepth,ink) }
        let x = cursorPosition
        let depth: CGFloat = tickDepth - 8
        bar(x-1,0,2,depth,accent)
        let center = point(x,depth)
        func disk(_ radius: CGFloat) -> NSBezierPath {
            NSBezierPath(ovalIn:NSRect(x:center.x-radius,y:center.y-radius,
                                       width:radius*2,height:radius*2))
        }
        let radius: CGFloat = measuring ? 7.5 : 6
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
        shadow.shadowBlurRadius = 3
        shadow.shadowOffset = NSSize(width:0,height:-1)
        shadow.set()
        NSColor.white.setFill()
        disk(radius+1.25).fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting:orange,ending:accent)?.draw(in:disk(radius),angle:90)
        NSColor.white.setFill()
        disk(2).fill()
    }
    override func resetCursorRects() {
        super.resetCursorRects()
        guard length > 0 else { return }
        // Let AppKit restore the cursor when leaving a handle, even across windows.
        for center in handles {
            addCursorRect(handleRect(center),cursor:Self.rotationCursor)
        }
        for rect in resizeRects {
            addCursorRect(rect,cursor:vertical ? .resizeUpDown : .resizeLeftRight)
        }
        addCursorRect(measurementRect,cursor:vertical ? .resizeUpDown : .resizeLeftRight)
    }
    override func mouseDown(with event:NSEvent) {
        let p = convert(event.locationInWindow,from:nil)
        if length > 0, let i = handles.firstIndex(where:{ handleRect($0).contains(p) }), let window {
            if event.clickCount == 2 {
                toggleOrientation()
                return
            }
            pressedHandle = i
            startPointer = window.convertPoint(toScreen:event.locationInWindow)
            return
        }
        if length > 0 && grip.contains(p) {
            dragStart = (vertical ? p.y : p.x, length)
            update()
            return
        }
        measuring = length > 0 && measurementRect.contains(p)
        if measuring { mouseDragged(with:event) }
        else { window?.performDrag(with:event) }
    }
    override func mouseDragged(with event:NSEvent) {
        let p = convert(event.locationInWindow,from:nil)
        if let i = pressedHandle, let window {
            if activeHandle == nil {
                activeHandle = i
                NSCursor.closedHand.push()
            }
            turn(handles[1-i], startPointer, window.convertPoint(toScreen:event.locationInWindow))
            return
        }
        if let start = dragStart {
            resize(start.length + ((vertical ? p.y : p.x) - start.axis)/step)
            return
        }
        guard measuring else { return }
        mark = min(length,max(0,((vertical ? p.y : p.x)-edge)/step))
        update()
    }
    override func mouseUp(with event:NSEvent) {
        pressedHandle = nil
        measuring = false
        if activeHandle != nil {
            activeHandle = nil
            endTurn()
            NSCursor.pop()
            updateTrackingAreas()
            window?.invalidateCursorRects(for:self)
        }
        if resizing {
            dragStart = nil
            finishResize()
            updateTrackingAreas()
        }
        needsDisplay = true
    }
}

final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let panel = Panel(contentRect:.zero,styleMask:[.borderless],backing:.buffered,defer:false)
    let scale = ScaleView()
    let carrier = NSView()
    var angle: CGFloat = 0
    var rotationStart: (angle: CGFloat, pivot: CGPoint)?
    private let snapDistance: CGFloat = 3
    private let releaseDistance: CGFloat = 5
    private var leavingInitialSnapZone = false
    var direction: CGFloat { angle - (scale.vertical ? 90 : 0) }

    func screenPoint(_ p: CGPoint) -> CGPoint {
        panel.convertPoint(toScreen:scale.convert(p,to:nil))
    }

    // Keep the opposite handle stationary even as the enclosing window changes size.
    func place(_ anchor: CGPoint, at fixed: CGPoint) {
        let radians = angle * .pi / 180
        let c = cos(radians), s = sin(radians)
        let size = scale.bounds.size
        let offset = CGPoint(x:anchor.x, y:size.height-anchor.y)
        let origin = CGPoint(x:fixed.x-offset.x*c+offset.y*s,y:fixed.y-offset.x*s-offset.y*c)
        let transform = CGAffineTransform(a:c,b:s,c:-s,d:c,tx:origin.x,ty:origin.y)
        let box = CGRect(origin:.zero,size:size).applying(transform).integral
        panel.setFrame(box,display:false)
        carrier.frameRotation = angle
        carrier.setFrameOrigin(CGPoint(x:origin.x-panel.frame.minX,y:origin.y-panel.frame.minY))
        panel.invalidateCursorRects(for:scale)
        panel.invalidateShadow()
        panel.contentView?.needsDisplay = true
    }

    func turn(anchor:CGPoint, from start:CGPoint, to pointer:CGPoint) {
        if rotationStart == nil {
            rotationStart = (angle,screenPoint(anchor))
            // Let fine adjustments start freely, even after releasing near a right angle.
            leavingInitialSnapZone = abs(angle.remainder(dividingBy:90)) <= snapDistance
        }
        guard let base = rotationStart else { return }
        func bearing(_ p:CGPoint) -> CGFloat { atan2(p.y-base.pivot.y,p.x-base.pivot.x) }
        let raw = base.angle + (bearing(pointer)-bearing(start))*180 / .pi
        let nearest = (raw/90).rounded()*90
        let initialAxis = (base.angle / 90).rounded() * 90
        if abs((raw - initialAxis).remainder(dividingBy: 360)) > snapDistance {
            leavingInitialSnapZone = false
        }
        let threshold = scale.snapped ? releaseDistance : snapDistance
        scale.snapped = !leavingInitialSnapZone && abs(raw-nearest) <= threshold
        angle = (scale.snapped ? nearest : raw).truncatingRemainder(dividingBy:360)
        place(anchor,at:base.pivot)
        update()
    }

    func finishTurn() {
        rotationStart = nil
        scale.snapped = false
        guard scale.length > 0 else { return }
        if let visible = NSScreen.screens.first(where: { $0.display == target })?.visibleFrame {
            let maxLength = capacity(in:visible)
            if scale.length > maxLength || scale.length < min(maxLength,CGFloat(preferred)) {
                scale.length = min(maxLength,max(minimumLength,CGFloat(preferred)))
                layout(in:visible,anchored:true)
            }
            var f = panel.frame
            f.origin.x = min(max(f.minX,visible.minX),visible.maxX-f.width)
            f.origin.y = min(max(f.minY,visible.minY),visible.maxY-f.height)
            panel.setFrameOrigin(f.origin)
        }
        update()
    }
    let glass = NSGlassEffectView()
    let stack = NSStackView()
    let readout = NSTextField(labelWithString:"")
    let status = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
    var target: CGDirectDisplayID = 0
    var preferred = UserDefaults.standard.integer(forKey:"length")
    var pinned = true
    let model: String = {
        var size = 0
        guard sysctlbyname("hw.model",nil,&size,nil,0) == 0, size > 0 else { return "" }
        var bytes = [CChar](repeating:0,count:size)
        guard sysctlbyname("hw.model",&bytes,&size,nil,0) == 0 else { return "" }
        return bytes.withUnsafeBufferPointer { String(cString:$0.baseAddress!) }
    }()
    private var screenInfo: ScreenInfo?
    private var infoWindow: NSPanel?
    private var estimated: Bool { screenInfo?.profile?.ppi == nil }
    private var displayTitle: String {
        guard let info = screenInfo else { return localized("display.error") }
        if info.selection == "custom" { return localized("screen.custom") + String(format:" · %.2f mm",info.width) }
        guard let profile = info.profile else { return localized(info.builtIn ? "display.builtin" : "display.external") }
        let basis = profile.ppi.map { "\($0) PPI" } ?? localized("display.diagonal")
        let source = info.selection == "auto" ? model : localized("screen.manual")
        return "\(profile.name) · \(source) · \(basis)"
    }

    @MainActor private func reloadInfo() {
        guard let window = infoWindow, let info = screenInfo else { return }
        presentScreenInfo(window,info:info) { [weak self] choice,width in
            guard let self, let screen = NSScreen.screens.first(where: { $0.display == self.target }),
                  ScreenInfo.storageKey(screen) == info.key else { return }
            info.save(choice,width:width)
            self.refresh()
        }
    }

    @MainActor @objc func showScreenInfo() {
        if infoWindow == nil {
            let window = Panel(contentRect:.zero,styleMask:[.titled,.closable],backing:.buffered,defer:false)
            window.isReleasedWhenClosed = false
            window.hidesOnDeactivate = false
            window.level = .floating
            window.collectionBehavior = [.moveToActiveSpace,.fullScreenAuxiliary]
            infoWindow = window
        }
        reloadInfo()
        if infoWindow?.isVisible == false { infoWindow?.center() }
        NSApp.activate(ignoringOtherApps:true)
        infoWindow?.makeKeyAndOrderFront(nil)
    }
    var controls:[NSButton] = []
    var readWidth: NSLayoutConstraint!
    func applicationDidFinishLaunching(_ notification:Notification) {
        if preferred <= 0 { preferred = 200 }
        scale.vertical = UserDefaults.standard.bool(forKey:"vertical")
        scale.inch = UserDefaults.standard.bool(forKey:"inch")
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
        panel.contentView = NSView()
        panel.contentView?.addSubview(carrier)
        carrier.addSubview(scale)
        scale.turn = { [weak self] in self?.turn(anchor:$0,from:$1,to:$2) }
        scale.toggleOrientation = { [weak self] in self?.toggleOrientation() }
        scale.endTurn = { [weak self] in self?.finishTurn() }
        panel.delegate = self
        let unit = scale.unitButton
        unit.isBordered = false
        unit.font = .systemFont(ofSize:11, weight:.medium)
        unit.contentTintColor = .secondaryLabelColor
        unit.wantsLayer = true
        unit.layer?.cornerRadius = 8
        unit.layer?.backgroundColor = NSColor.systemGray.withAlphaComponent(0.12).cgColor
        unit.target = self
        unit.action = #selector(units)
        scale.addSubview(unit)
        scale.resize = { [weak self] in self?.resize(to:$0) }
        scale.finishResize = { [weak self] in
            guard let self else { return }
            UserDefaults.standard.set(self.preferred,forKey:"length")
            self.update()
        }
        scale.update = { [weak self] in self?.update() }
        glass.cornerRadius = 22
        glass.tintColor = NSColor.systemGray.withAlphaComponent(0.09)
        stack.spacing = 4
        stack.edgeInsets = NSEdgeInsets(top:6,left:8,bottom:6,right:8)
        glass.contentView = stack
        scale.addSubview(glass)
        readout.font = .monospacedDigitSystemFont(ofSize:15,weight:.semibold)
        readout.alignment = .center
        readout.textColor = .systemOrange
        readWidth = readout.widthAnchor.constraint(equalToConstant:110)
        readWidth.isActive = true
        stack.addArrangedSubview(readout)
        func button(_ symbol:String,_ key:String,_ action:Selector) {
            let b = NSButton(title:"",target:self,action:action)
            b.isBordered = false
            b.image = NSImage(systemSymbolName:symbol,accessibilityDescription:nil)
            b.identifier = NSUserInterfaceItemIdentifier(key)
            b.widthAnchor.constraint(equalToConstant:32).isActive = true
            b.heightAnchor.constraint(equalToConstant:30).isActive = true
            stack.addArrangedSubview(b)
            controls.append(b)
        }
        button("pin.fill","pin",#selector(pin))
        button("ellipsis.circle","options",#selector(options))
        button("xmark","hide",#selector(hide))
        status.button?.image = NSImage(systemSymbolName:"ruler",accessibilityDescription:nil)
        status.button?.target = self
        status.button?.action = #selector(toggle)
        status.button?.sendAction(on:[.leftMouseUp,.rightMouseUp])
        localizeControls()
        refresh()
        showRuler()
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showRuler()
        return true
    }
    private func showRuler() {
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }
    @objc func hide() { panel.orderOut(nil) }
    @objc func toggle() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            if let b = status.button { menu().popUp(positioning:nil,at:.zero,in:b) }
        } else if panel.isVisible { hide() } else { showRuler() }
    }
    func toggleOrientation() {
        guard let screen = panel.screen else { return }
        let frame = screen.visibleFrame
        let center = screenPoint(CGPoint(x:scale.bounds.midX,y:scale.bounds.midY))
        let horizontal = abs(direction.remainder(dividingBy:180)) <= 45
        angle = 0
        scale.vertical = horizontal
        refresh()
        let size = panel.frame.size
        let x = min(max(center.x-size.width/2,frame.minX),frame.maxX-size.width)
        let y = min(max(center.y-size.height/2,frame.minY),frame.maxY-size.height)
        panel.setFrameOrigin(CGPoint(x:x.rounded(),y:y.rounded()))
        scale.updateTrackingAreas()
    }
    @objc func units() { scale.inch.toggle()
        UserDefaults.standard.set(scale.inch,forKey:"inch")
        scale.layoutUnitButton()
        update() }
    @objc func pin() {
        pinned.toggle()
        panel.level = pinned ? .floating : .normal
        update()
    }
    @objc func options() { menu().popUp(positioning:nil,at:.zero,in:controls[1]) }
    private var aboutWindow: NSPanel?
    @MainActor @objc func showAbout() {
        if aboutWindow == nil { aboutWindow = makeAboutWindow() }
        NSApp.activate(ignoringOtherApps: true)
        aboutWindow?.makeKeyAndOrderFront(nil)
    }
    private func localizeControls() {
        for button in controls {
            guard let key = button.identifier?.rawValue else { continue }
            button.toolTip = localized(key)
            button.setAccessibilityLabel(button.toolTip)
        }
        status.button?.setAccessibilityLabel(localized("name"))
        status.button?.toolTip = localized("status")
    }

    @MainActor @objc func chooseLanguage(_ item: NSMenuItem) {
        guard let language = item.representedObject as? AppLanguage,
              language != AppLanguage.current else { return }
        AppLanguage.current = language
        localizeControls()
        scale.layoutUnitButton()
        update()
        if let aboutWindow { refreshAboutWindow(aboutWindow) }
        reloadInfo()
    }

    func menu() -> NSMenu {
        let m = NSMenu()
        let displayItem = m.addItem(withTitle: displayTitle, action: #selector(showScreenInfo), keyEquivalent: "")
        displayItem.target = self
        displayItem.toolTip = localized("screen.title")
        for hint in [
            localized("hint.measure"),
            localized("hint.move"),
            localized("hint.resize"),
            localized("hint.rotate"),
            localized("hint.orientation")
        ] {
            m.addItem(withTitle:hint,action:nil,keyEquivalent:"")
        }
        m.addItem(.separator())
        let languageMenu = NSMenu(title: localized("menu.language"))
        for language in AppLanguage.allCases {
            let item = languageMenu.addItem(withTitle: language.title, action: #selector(chooseLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = language
            item.state = language == AppLanguage.current ? .on : .off
        }
        m.addItem(withTitle: languageMenu.title, action: nil, keyEquivalent: "").submenu = languageMenu
        m.addItem(withTitle:localized("menu.about"),action:#selector(showAbout),keyEquivalent:"").target = self
        m.addItem(withTitle:localized("menu.quit"),action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        return m
    }
    func update() {
        let value = scale.resizing ? scale.length : scale.mark
        let text = scale.inch ? String(format:"%.3f in",value/25.4) : String(format:"%.1f mm",value)
        readout.stringValue = scale.length == 0 ? localized("display.error") : (estimated ? "≈ " : "") + text
        if scale.activeHandle != nil {
            let degrees = (360-direction).truncatingRemainder(dividingBy:360)
            readout.stringValue = (scale.snapped ? "✓ " : "") + String(format:"%.1f°",degrees)
        }
        readout.textColor = scale.snapped ? .systemGreen : .systemOrange
        readout.toolTip = estimated ? displayTitle : localized("measurement")
        controls[0].contentTintColor = pinned ? .controlAccentColor : .labelColor
        scale.needsDisplay = true
    }
    func applicationDidChangeScreenParameters(_ notification:Notification) { refresh() }
    func windowDidChangeScreen(_ notification:Notification) {
        if rotationStart == nil, let screen = panel.screen,screen.display != target {
            DispatchQueue.main.async { self.refresh() }
        }
    }
    func refresh() {
        guard let s = NSScreen.screens.first(where:{$0.builtin}) ?? NSScreen.main else { return }
        target = s.display
        let info = ScreenInfo(screen:s,model:model)
        screenInfo = info
        let v = scale.vertical
        let frame = s.visibleFrame
        scale.step = info.step
        if infoWindow?.isVisible == true { DispatchQueue.main.async { self.reloadInfo() } }
        let limit = capacity(in:frame)
        scale.length = CGDisplayIsInMirrorSet(target) == 0 && limit > 0
            ? min(limit,max(minimumLength,CGFloat(preferred))) : 0
        layout(in:frame, anchored:false)
        for (k,val) in ["inch":scale.inch,"vertical":v] { UserDefaults.standard.set(val,forKey:k) }
    }
    private func capacity(in frame:NSRect) -> CGFloat {
        guard scale.step > 0 else { return 0 }
        let r = direction * .pi / 180
        let c = abs(cos(r)), s = abs(sin(r))
        let depth: CGFloat = scale.vertical ? 162 : 124
        let width = (frame.width - depth*s - 2) / max(c,0.000001)
        let height = (frame.height - depth*c - 2) / max(s,0.000001)
        return max(0,floor((floor(min(width,height))-48)/scale.step))
    }
    private var minimumLength: CGFloat { ceil((370-48)/scale.step) }
    func resize(to requested: CGFloat) {
        guard let screen = panel.screen, scale.length > 0 else { return }
        let frame = screen.visibleFrame
        let r = direction * .pi / 180
        let dx = cos(r), dy = sin(r)
        var room = CGFloat.greatestFiniteMagnitude
        for p in [CGPoint.zero,scale.point(0,scale.vertical ? scale.bounds.width : scale.bounds.height)] {
            let a = screenPoint(p)
            if abs(dx)>0.00001 { room = min(room,((dx>0 ? frame.maxX : frame.minX)-a.x)/dx) }
            if abs(dy)>0.00001 { room = min(room,((dy>0 ? frame.maxY : frame.minY)-a.y)/dy) }
        }
        let maximum = floor((room-48)/scale.step)
        guard maximum >= minimumLength else { return }
        let next = min(maximum,max(minimumLength,requested.rounded()))
        guard next != scale.length else { return }
        preferred = Int(next)
        scale.length = next
        layout(in:frame, anchored:true)
    }
    private func layout(in frame:NSRect, anchored:Bool) {
        let v = scale.vertical
        if scale.length > 0 { scale.mark = min(scale.mark,scale.length) }
        let upright = v && scale.length > 0
        let long = max(370,ceil(scale.length*scale.step)+48)
        let size = upright ? NSSize(width:162,height:long) : NSSize(width:long,height:124)
        let fixed = screenPoint(.zero)
        let unchanged = scale.bounds.size == size && panel.screen?.display == target && frame.contains(panel.frame)
        carrier.setFrameSize(size)
        scale.frame = NSRect(origin:.zero,size:size)
        if anchored || unchanged {
            place(.zero,at:fixed)
        } else {
            place(CGPoint(x:size.width/2,y:size.height/2),at:CGPoint(x:frame.midX,y:frame.midY))
        }
        scale.layoutUnitButton()
        scale.updateTrackingAreas()
        panel.invalidateCursorRects(for:scale)
        stack.orientation = upright ? .vertical : .horizontal
        stack.alignment = upright ? .centerX : .centerY
        readWidth.constant = upright ? 78 : (scale.length == 0 ? 276 : 110)
        readout.font = .monospacedDigitSystemFont(ofSize:upright ? 12 : 15,weight:.semibold)
        for b in controls { b.isHidden = scale.length == 0 && b != controls.last }
        let fit = stack.fittingSize
        glass.frame = NSRect(x:upright ? 64 : round((long-fit.width)/2),y:upright ? round((long-fit.height)/2) : 69,width:fit.width,height:fit.height)
        update()
    }
}
let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
