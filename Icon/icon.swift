// The app's icon, drawn rather than exported: the mark is Drice's
// Subtract.svg, read from its own path data rather than loaded as an image,
// so it stays a crisp vector at every size instead of a raster scaled up.
// The icon puts it on a plate — a Dock icon has to be an opaque square
// whether the logo itself wants a background or not.

import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "AppIcon.iconset")

/// A dev build (build.sh) puts the mark on a yellow plate rather than a white
/// one, as Chrome Canary does, so the build from a worktree and the installed
/// app are told apart at a glance: in the Dock, in ⌘Tab, at 16 points.
let dev = ProcessInfo.processInfo.environment["SEARCH_DEV"] == "1"
let plateColor = dev ? NSColor(srgbRed: 1.0, green: 0.8, blue: 0.2, alpha: 1) : NSColor(srgbRed: 37.0 / 255, green: 99.0 / 255, blue: 235.0 / 255, alpha: 1)
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

/// Drice's Subtract.svg (22 September 2026): a pill with an S cut out of it,
/// on its own 608 × 276 canvas. The same path is in Design.swift's
/// `Logomark` and in the website's mark — one shape, three places.
let canvas = (width: 36.0, height: 44.0)
let markData = "M0 0H1V1H0ZM2 2H3V3H2ZM6 2H7V3H6ZM0 4H1V5H0ZM2 4H3V5H2ZM4 4H5V5H4ZM6 4H7V5H6ZM0 6H1V7H0ZM2 6H3V7H2ZM4 6H5V7H4ZM6 6H7V7H6ZM0 8H1V9H0ZM2 8H3V9H2ZM4 8H5V9H4ZM6 8H7V9H6ZM1 9H2V10H1ZM3 9H4V10H3ZM5 9H6V10H5ZM0 10H1V11H0ZM2 10H3V11H2ZM4 10H5V11H4ZM6 10H7V11H6ZM1 11H2V12H1ZM3 11H4V12H3ZM5 11H6V12H5ZM7 11H8V12H7ZM0 12H1V13H0ZM2 12H3V13H2ZM4 12H5V13H4ZM6 12H7V13H6ZM1 13H2V14H1ZM3 13H4V14H3ZM5 13H6V14H5ZM7 13H8V14H7ZM0 14H1V15H0ZM2 14H3V15H2ZM4 14H5V15H4ZM6 14H8V15H6ZM1 15H2V16H1ZM3 15H4V16H3ZM5 15H6V16H5ZM7 15H8V16H7ZM0 16H8V17H0ZM1 17H2V18H1ZM3 17H4V18H3ZM5 17H6V18H5ZM7 17H8V18H7ZM0 18H8V19H0ZM1 19H2V20H1ZM3 19H4V20H3ZM5 19H6V20H5ZM7 19H8V20H7ZM0 20H8V21H0ZM0 21H2V22H0ZM3 21H6V22H3ZM7 21H8V22H7ZM0 22H8V23H0ZM1 23H8V24H1ZM0 24H8V25H0ZM0 25H8V26H0ZM0 26H8V27H0ZM0 27H8V28H0ZM0 28H8V29H0ZM0 29H8V30H0ZM0 30H8V31H0ZM0 31H8V32H0ZM0 32H8V33H0ZM0 33H8V34H0ZM0 34H8V35H0ZM0 35H8V36H0ZM0 36H23V37H0ZM24 36H25V37H24ZM26 36H27V37H26ZM28 36H29V37H28ZM30 36H31V37H30ZM32 36H33V37H32ZM0 37H18V38H0ZM19 37H20V38H19ZM21 37H22V38H21ZM23 37H24V38H23ZM25 37H26V38H25ZM29 37H30V38H29ZM0 38H21V39H0ZM22 38H23V39H22ZM24 38H25V39H24ZM26 38H27V39H26ZM28 38H29V39H28ZM30 38H31V39H30ZM0 39H16V40H0ZM17 39H18V40H17ZM19 39H20V40H19ZM21 39H22V40H21ZM23 39H24V40H23ZM27 39H28V40H27ZM0 40H23V41H0ZM24 40H25V41H24ZM26 40H27V41H26ZM28 40H29V41H28ZM30 40H31V41H30ZM32 40H33V41H32ZM0 41H18V42H0ZM19 41H20V42H19ZM21 41H22V42H21ZM23 41H24V42H23ZM25 41H26V42H25ZM27 41H28V42H27ZM29 41H30V42H29ZM0 42H21V43H0ZM22 42H23V43H22ZM24 42H25V43H24ZM26 42H27V43H26ZM28 42H29V43H28ZM30 42H31V43H30ZM0 43H16V44H0ZM17 43H18V44H17ZM19 43H20V44H19ZM21 43H22V44H21ZM23 43H24V44H23ZM25 43H26V44H25ZM27 43H28V44H27Z"

/// A tiny reader for the one path the mark is: absolute M, L, H, V, C, Z —
/// what Figma writes for a flattened shape, and nothing else.
func svgCommands(_ d: String) -> [(Character, [CGFloat])] {
    var out: [(Character, [CGFloat])] = []
    var current: Character?
    var numbers: [CGFloat] = []
    var token = ""
    func flushNumber() {
        if !token.isEmpty, let v = Double(token) { numbers.append(CGFloat(v)) }
        token = ""
    }
    for ch in d {
        if "MLHVCZmlhvcz".contains(ch) {
            flushNumber()
            if let current { out.append((current, numbers)) }
            current = ch
            numbers = []
        } else if ch == " " || ch == "," {
            flushNumber()
        } else if ch == "-" && !token.isEmpty && !token.hasSuffix("e") {
            flushNumber()
            token = "-"
        } else {
            token.append(ch)
        }
    }
    flushNumber()
    if let current { out.append((current, numbers)) }
    return out
}

/// The mark, fit to `fraction` of `plate`'s width and centred on it. SVG's y
/// grows downward and AppKit's upward, so every y is flipped on the way in;
/// the S is a hole, so the path is filled even-odd.
func markPath(in plate: NSRect, fraction: CGFloat) -> NSBezierPath {
    let scale = plate.width * fraction / canvas.width
    let ox = plate.midX - canvas.width * scale / 2
    let oy = plate.midY - canvas.height * scale / 2
    func pt(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
        NSPoint(x: ox + x * scale, y: oy + (canvas.height - y) * scale)
    }
    let path = NSBezierPath()
    path.windingRule = .evenOdd
    var last = NSPoint.zero
    var start = NSPoint.zero
    for (c, n) in svgCommands(markData) {
        switch c {
        case "M": last = NSPoint(x: n[0], y: n[1]); start = last; path.move(to: pt(n[0], n[1]))
        case "L": last = NSPoint(x: n[0], y: n[1]); path.line(to: pt(n[0], n[1]))
        case "H": last.x = n[0]; path.line(to: pt(last.x, last.y))
        case "V": last.y = n[0]; path.line(to: pt(last.x, last.y))
        case "C":
            var k = 0
            while k + 5 < n.count {
                path.curve(to: pt(n[k + 4], n[k + 5]), controlPoint1: pt(n[k], n[k + 1]), controlPoint2: pt(n[k + 2], n[k + 3]))
                last = NSPoint(x: n[k + 4], y: n[k + 5])
                k += 6
            }
        case "Z": path.close(); last = start
        default: break
        }
    }
    return path
}

func draw(_ size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    defer { image.unlockFocus() }

    // Apple's grid: the shape takes 824 of 1024, and its corners are 22.37%.
    let s = size / 1024
    let plate = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let radius = 824 * 0.2237 * s
    let shape = NSBezierPath(roundedRect: plate, xRadius: radius, yRadius: radius)

    plateColor.setFill()
    shape.fill()

    // The mark, black on the plate, at the proportion of Drice's search.jpg
    // (22 September 2026): 607 of a 1000-wide canvas, which on a plate that
    // is 824 of 1024 comes to three quarters of the plate.
    (dev ? NSColor.black : NSColor.white).setFill()
    markPath(in: plate, fraction: 0.53).fill()
    return image
}

func write(_ image: NSImage, to url: URL, pixels: Int) {
    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff)
    else { return }
    // The bitmap is asked for at the pixel size, whatever the screen thinks.
    let sized = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    sized.size = NSSize(width: pixels, height: pixels)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: sized)
    NSGraphicsContext.current?.imageInterpolation = .high
    rep.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    guard let png = sized.representation(using: .png, properties: [:]) else { return }
    try? png.write(to: url)
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let image = draw(CGFloat(pixels))
        let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
        write(image, to: out.appendingPathComponent(name), pixels: pixels)
    }
}
print("drew: \(out.path)")

// The same icon as an Icon Composer document, when a second path is given.
// macOS 26 lets the Dock show icons Dark, Clear or Tinted, and it can only
// do that well with an icon that says what each style should be: from the
// flat image above it made a darkened plate with the black mark still on
// it, black on black (#337). Here the plate and the mark are separate, so
// Dark turns them round — a white mark on the ink colour, the S showing the
// plate through it — and Tinted gets a white mark whose brightness the
// system tints. The light look is left as it is: the same white, the same
// ink, the mark at the same size, and no glass, gloss or shadow of its own.
// build.sh compiles it with actool; the images above stay the .icns.
if CommandLine.arguments.count > 2 {
    let doc = URL(fileURLWithPath: CommandLine.arguments[2])
    let assets = doc.appendingPathComponent("Assets")
    try? FileManager.default.removeItem(at: doc)
    try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)

    // An Icon Composer canvas is the plate, 1024 points across; the mark
    // takes the same share of it as it does of the plate drawn above.
    let width = 1024 * 0.53
    let height = width * canvas.height / canvas.width
    let svg = """
    <svg xmlns="http://www.w3.org/2000/svg" width="\(width)" height="\(height)" viewBox="0 0 \(Int(canvas.width)) \(Int(canvas.height))">\
    <path fill-rule="evenodd" fill="#FFFFFF" d="\(markData)"/></svg>
    """
    try svg.write(to: assets.appendingPathComponent("mark.svg"), atomically: true, encoding: .utf8)

    let white = #"{ "solid" : "srgb:1.00000,1.00000,1.00000,1.00000" }"#
    let yellow = #"{ "solid" : "srgb:1.00000,0.80000,0.20000,1.00000" }"#
    let ink = #"{ "solid" : "srgb:0.09000,0.09000,0.09000,1.00000" }"#
    // A dev build keeps its yellow in Dark too: the plate yellow in light,
    // the mark yellow on ink in dark.
    let blue = #"{"solid":"srgb:0.14510,0.38824,0.92157,1.00000"}"#
    let plate = dev ? yellow : blue
    let markFill = dev ? ink : white
    let json = """
    {
      "fill" : \(plate),
      "fill-specializations" : [
        { "value" : \(plate) },
        { "appearance" : "dark", "value" : \(ink) }
      ],
      "groups" : [
        {
          "layers" : [
            {
              "name" : "mark",
              "image-name" : "mark.svg",
              "glass" : false,
              "fill-specializations" : [
                { "value" : \(markFill) },
                { "appearance" : "dark", "value" : \(plate) },
                { "appearance" : "tinted", "value" : \(white) }
              ]
            }
          ],
          "shadow" : { "kind" : "none", "opacity" : 0.5 },
          "specular" : false,
          "translucency" : { "enabled" : false, "value" : 0.5 }
        }
      ],
      "supported-platforms" : { "squares" : [ "macOS" ] }
    }
    """
    try json.write(to: doc.appendingPathComponent("icon.json"), atomically: true, encoding: .utf8)
    print("wrote: \(doc.path)")
}
