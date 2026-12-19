import AppKit

let width = 660, height = 400
for factor in [1,2] {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil, pixelsWide:width*factor,
        pixelsHigh:height*factor,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,
        isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    bitmap.size = NSSize(width:width,height:height)
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)!
    let orange = NSColor(srgbRed:1,green:0.42,blue:0.02,alpha:1)
    let ink = NSColor(srgbRed:0.13,green:0.16,blue:0.21,alpha:1)
    let rect = NSRect(origin:.zero,size:bitmap.size)
    NSGradient(starting:NSColor(white:0.96,alpha:1),ending:.white)?.draw(in:rect,angle:90)
    for i in 0...80 {
        let major = i%5 == 0
        (i <= 40 ? orange : ink.withAlphaComponent(0.25)).setFill()
        NSRect(x:10+i*8,y:0,width:major ? 2:1,height:major ? 18:8).fill()
    }
    func label(_ text:String,_ y:CGFloat,_ size:CGFloat,_ weight:NSFont.Weight) {
        let s = NSAttributedString(string:text,attributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:ink])
        s.draw(at:NSPoint(x:330-s.size().width/2,y:y))
    }
    label("MacRuler",321,34,.bold)
    label("Drag MacRuler to Applications to install.",82,17,.medium)
    label("将 MacRuler 拖入「应用程序」即可安装",54,14,.regular)
    let arrow = NSBezierPath()
    arrow.move(to:NSPoint(x:286,y:218))
    arrow.line(to:NSPoint(x:374,y:218))
    arrow.move(to:NSPoint(x:356,y:236))
    arrow.line(to:NSPoint(x:374,y:218))
    arrow.line(to:NSPoint(x:356,y:200))
    arrow.lineWidth = 6
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    orange.setStroke()
    arrow.stroke()
    try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"bg\(factor).png"))
}
