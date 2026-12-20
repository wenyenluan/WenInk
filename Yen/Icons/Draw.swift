// WenInk's menu glyph. Coordinates in the 16-point menu grid, origin at top left.
import AppKit

func draw(_ n: Int) {
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: image)!
    let g = context.cgContext
    g.translateBy(x: 0, y: CGFloat(n))
    g.scaleBy(x: CGFloat(n)/16, y: -CGFloat(n)/16)
    g.setFillColor(NSColor.black.cgColor)
    func brush(_ x: CGFloat,_ y: CGFloat,_ curves: [[CGFloat]]) {
        g.move(to: CGPoint(x:x,y:y))
        for c in curves {
            g.addCurve(to: CGPoint(x:c[4],y:c[5]), control1: CGPoint(x:c[0],y:c[1]),
                       control2: CGPoint(x:c[2],y:c[3]))
        }
        g.closePath()
        g.fillPath()
    }
    brush(6.35,0.7, [[7.6,0.55,9.8,1.35,8.7,3.02],[7.65,4,7.05,1.95,6.35,0.7]])
    brush(0.9,4.85, [[4.2,4.8,9.7,3.36,12.85,3.25],[14.35,3.18,15.6,5,13.75,5],
        [9.45,4.68,6.65,5.5,2.95,6.27],[2,6.52,1.3,5.8,0.9,4.85]])
    brush(9.35,5.2, [[10.8,5.1,11.8,6.25,10.8,7.14],[8.4,10.85,4.9,14.15,0.75,14.52],
        [4.6,12.42,9.45,7.76,9.35,5.2]])
    brush(4.18,6.68, [[6.05,6.9,9.12,10.88,12.44,11.88],[14.05,12.4,15.55,12.63,15.22,14.05],
        [14.86,15.5,13.32,15.24,12.24,14.36],[9.23,12.59,5.37,8.73,4.18,6.68]])
    image.size = NSSize(width:16,height:16)
    let name = n == 16 ? "WenInk.tiff" : "WenInk@2x.tiff"
    try! image.tiffRepresentation!.write(to: URL(fileURLWithPath:name))
}
draw(16)
draw(32)
