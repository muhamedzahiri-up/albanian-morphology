// Render the original artwork at each macOS icon size without cropping or stretching it.
import CoreGraphics
import Foundation
import ImageIO

let source = URL(fileURLWithPath: "Assets/Trajta.png")
let output = URL(fileURLWithPath: ".build/Trajta.iconset", isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
guard let file = CGImageSourceCreateWithURL(source as CFURL, nil),
      let artwork = CGImageSourceCreateImageAtIndex(file, 0, nil) else {
    throw CocoaError(.fileReadCorruptFile)
}

func render(_ pixels: Int, to destination: URL) throws {
    guard let canvas = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                                 bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                 bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
        throw CocoaError(.fileWriteUnknown)
    }
    let size = CGFloat(pixels)
    let inset = size * 0.09
    let plate = CGRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
    let radius = plate.width * 0.225
    canvas.addPath(CGPath(roundedRect: plate, cornerWidth: radius, cornerHeight: radius, transform: nil))
    canvas.clip()
    canvas.interpolationQuality = .high

    // Continue the photo's border colors into the square's top and bottom margins.
    let height = plate.width * CGFloat(artwork.height) / CGFloat(artwork.width)
    let frame = CGRect(x: plate.minX, y: plate.midY - height / 2, width: plate.width, height: height)
    for top in [false, true] {
        let edge = CGRect(x: 0, y: top ? artwork.height - 1 : 0, width: artwork.width, height: 1)
        if let strip = artwork.cropping(to: edge) {
            let pad = CGRect(x: plate.minX, y: top ? plate.minY : frame.maxY - 1,
                             width: plate.width, height: frame.minY - plate.minY + 1)
            canvas.draw(strip, in: pad)
        }
    }
    canvas.draw(artwork, in: frame)
    guard let image = canvas.makeImage(),
          let writer = CGImageDestinationCreateWithURL(destination as CFURL, "public.png" as CFString, 1, nil) else {
        throw CocoaError(.fileWriteUnknown)
    }
    CGImageDestinationAddImage(writer, image, nil)
    guard CGImageDestinationFinalize(writer) else { throw CocoaError(.fileWriteUnknown) }
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 2 ? "@2x" : ""
        let name = "icon_\(points)x\(points)\(suffix).png"
        try render(points * scale, to: output.appendingPathComponent(name))
    }
}
