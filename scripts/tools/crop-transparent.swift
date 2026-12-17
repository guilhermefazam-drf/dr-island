// Crops a PNG to its non-transparent pixels (plus a small margin). Usage: swift scripts/tools/crop-transparent.swift <png>...
import AppKit

for path in CommandLine.arguments.dropFirst() {
    guard let rep = NSBitmapImageRep(data: (try? Data(contentsOf: URL(fileURLWithPath: path))) ?? Data()),
          let image = rep.cgImage else { print("ignorado: \(path)"); continue }
    var (minX, minY, maxX, maxY) = (rep.pixelsWide, rep.pixelsHigh, -1, -1)
    for y in stride(from: 0, to: rep.pixelsHigh, by: 2) {
        for x in stride(from: 0, to: rep.pixelsWide, by: 2) where (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.02 {
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        }
    }
    guard maxX >= 0 else { continue }
    let margin = 8
    let rect = CGRect(x: max(minX - margin, 0), y: max(minY - margin, 0),
                      width: min(maxX + margin, rep.pixelsWide - 1) - max(minX - margin, 0) + 1,
                      height: min(maxY + margin, rep.pixelsHigh - 1) - max(minY - margin, 0) + 1)
    guard let cropped = image.cropping(to: rect),
          let png = NSBitmapImageRep(cgImage: cropped).representation(using: .png, properties: [:]) else { continue }
    try png.write(to: URL(fileURLWithPath: path))
}
