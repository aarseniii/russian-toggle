import Cocoa

// Perched bullfinch (snegir / punatulkku).
// All bird geometry lives in one 100 x 100 design space (y up, bird faces left),
// shared by the menu bar glyph and the app icon so both are the same bird.

private func bfP(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

/// Full silhouette: stubby beak, round crown, plump body and a slim tail held out behind.
private func bfBirdPath() -> CGPath {
    let p = CGMutablePath()
    p.move(to: bfP(13, 62))                                                          // beak tip
    p.addCurve(to: bfP(22, 70), control1: bfP(15.5, 66), control2: bfP(18.5, 69))    // culmen
    p.addCurve(to: bfP(36.5, 83.5), control1: bfP(23, 78), control2: bfP(28.5, 83.5)) // forehead -> crown
    p.addCurve(to: bfP(50, 79.5), control1: bfP(43.5, 83.5), control2: bfP(47.5, 81.8)) // crown -> nape
    p.addCurve(to: bfP(74.5, 51.5), control1: bfP(57.5, 75.5), control2: bfP(73.5, 67)) // back -> rump
    p.addCurve(to: bfP(80.5, 44), control1: bfP(75.2, 47.5), control2: bfP(77.5, 45.5)) // rump -> tail
    p.addLine(to: bfP(93, 37.5))                                                     // tail, upper edge
    p.addLine(to: bfP(91, 32))                                                       // tail tip (square)
    p.addLine(to: bfP(70, 38.5))                                                     // tail, lower edge
    p.addCurve(to: bfP(50, 28), control1: bfP(64, 31), control2: bfP(57.5, 28))      // vent -> belly
    p.addCurve(to: bfP(26, 44.5), control1: bfP(37.5, 28), control2: bfP(27, 35))    // breast
    p.addCurve(to: bfP(23.5, 56), control1: bfP(25, 50), control2: bfP(24, 53.5))    // throat
    p.addCurve(to: bfP(13, 62), control1: bfP(19, 56.5), control2: bfP(15, 59))      // lower mandible
    p.closeSubpath()
    return p
}

/// Everything behind the vent-rump line, i.e. the tail.
private func bfTailRegion() -> CGPath {
    let p = CGMutablePath()
    p.addLines(between: [bfP(62, 30), bfP(85, 55), bfP(120, 55), bfP(120, -10), bfP(62, -10)])
    p.closeSubpath()
    return p
}

/// Line separating the folded wing from the body (used as a detail in the glyph).
private func bfWingLinePath() -> CGPath {
    let p = CGMutablePath()
    p.move(to: bfP(44, 61))
    p.addCurve(to: bfP(66, 44), control1: bfP(53, 60), control2: bfP(61, 53))
    return p
}

private let bfEye = bfP(31, 68)
private let bfBranchA = bfP(8, 23)
private let bfBranchB = bfP(86, 23)

private func bfBranchPath() -> CGPath {
    let p = CGMutablePath()
    p.move(to: bfBranchA)
    p.addLine(to: bfBranchB)
    return p
}

// MARK: - Menu bar glyph

func makeMenuBarIcon(on: Bool) -> NSImage {
    let size = NSSize(width: 22, height: 16)
    let img = NSImage(size: size, flipped: false) { _ in
        guard let cg = NSGraphicsContext.current?.cgContext else { return false }
        let s: CGFloat = 0.23                // pt per design unit
        let w: CGFloat = 1.35 / s            // outline weight
        let gap: CGFloat = 0.8 / s           // clearance around the branch
        cg.saveGState()
        cg.translateBy(x: 0.4 - 4.5 * s, y: -18.6 * s)
        cg.scaleBy(x: s, y: s)
        cg.beginTransparencyLayer(auxiliaryInfo: nil)
        cg.setFillColor(NSColor.black.cgColor)
        cg.setStrokeColor(NSColor.black.cgColor)
        cg.setLineJoin(.round)
        cg.setLineCap(.round)
        cg.setLineWidth(w)

        let bird = bfBirdPath()
        if on {
            cg.addPath(bird); cg.drawPath(using: .fillStroke)
        } else {
            cg.addPath(bird); cg.strokePath()
            // The bullfinch's black tail stays solid in the outline state.
            cg.saveGState()
            cg.addPath(bfTailRegion()); cg.clip()
            cg.addPath(bird); cg.drawPath(using: .fillStroke)
            cg.restoreGState()
        }

        let r: CGFloat = 0.8 / s
        let eye = CGRect(x: bfEye.x - r, y: bfEye.y - r, width: 2 * r, height: 2 * r)
        if on { cg.setBlendMode(.destinationOut) }
        cg.fillEllipse(in: eye)

        // Folded wing: drawn line when outlined, carved line when filled.
        cg.setLineWidth(on ? 0.85 / s : w)
        cg.addPath(bfWingLinePath()); cg.strokePath()
        cg.setBlendMode(.normal)

        // Branch passes in front of the belly: knock out a clearance, then draw it.
        cg.setBlendMode(.destinationOut)
        cg.setLineWidth(w + 2 * gap)
        cg.addPath(bfBranchPath()); cg.strokePath()
        cg.setBlendMode(.normal)
        cg.setLineWidth(w)
        cg.addPath(bfBranchPath()); cg.strokePath()

        cg.endTransparencyLayer()
        cg.restoreGState()
        return true
    }
    img.isTemplate = true
    return img
}

// MARK: - App icon

private func bfColor(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

private func bfLinear(_ cg: CGContext, _ c0: CGColor, _ c1: CGColor, from p0: CGPoint, to p1: CGPoint) {
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [c0, c1] as CFArray, locations: [0, 1])!
    cg.drawLinearGradient(g, start: p0, end: p1, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

private func bfRadial(_ cg: CGContext, _ c0: CGColor, _ c1: CGColor, at c: CGPoint, radius: CGFloat) {
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [c0, c1] as CFArray, locations: [0, 1])!
    cg.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: radius, options: [.drawsAfterEndLocation])
}

/// Rounded square with Apple-style continuous corners (three-segment corner approximation).
private func bfSquircle(_ rect: CGRect, radius r: CGFloat) -> CGPath {
    // Corner geometry for the top-right corner in a y-up, corner-relative frame
    // (dx measured leftwards from maxX, dy downwards from maxY); mirrored for the other three.
    let seg: [(CGFloat, CGFloat)] = [(1.52866483, 0), (1.08849323, 0), (0.86840689, 0), (0.63149399, 0.07491100),
                                     (0.37282392, 0.16905899), (0.16905899, 0.37282392), (0.07491100, 0.63149399),
                                     (0, 0.86840701), (0, 1.08849299), (0, 1.52866483)]
    let p = CGMutablePath()
    let corners: [(CGPoint, CGFloat, CGFloat, Bool)] = [   // corner point, x sign, y sign, swap order
        (CGPoint(x: rect.maxX, y: rect.maxY), -1, -1, false),
        (CGPoint(x: rect.maxX, y: rect.minY), -1, 1, true),
        (CGPoint(x: rect.minX, y: rect.minY), 1, 1, false),
        (CGPoint(x: rect.minX, y: rect.maxY), 1, -1, true),
    ]
    for (i, (c, sx, sy, swap)) in corners.enumerated() {
        let pts = seg.map { (u, v) -> CGPoint in
            let (dx, dy) = swap ? (v, u) : (u, v)
            return CGPoint(x: c.x + sx * dx * r, y: c.y + sy * dy * r)
        }
        if i == 0 { p.move(to: pts[0]) } else { p.addLine(to: pts[0]) }
        p.addCurve(to: pts[3], control1: pts[1], control2: pts[2])
        p.addCurve(to: pts[6], control1: pts[4], control2: pts[5])
        p.addCurve(to: pts[9], control1: pts[7], control2: pts[8])
    }
    p.closeSubpath()
    return p
}

func drawAppIcon(size: CGFloat) {
    guard let cg = NSGraphicsContext.current?.cgContext else { return }
    cg.saveGState()
    cg.scaleBy(x: size / 1024, y: size / 1024)

    let tile = bfSquircle(CGRect(x: 100, y: 100, width: 824, height: 824), radius: 185)

    // Tile with a soft drop shadow.
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -10), blur: 26, color: bfColor(0x0B2240, 0.32))
    cg.addPath(tile); cg.setFillColor(bfColor(0xC9DCEF)); cg.fillPath()
    cg.restoreGState()

    cg.saveGState()
    cg.addPath(tile); cg.clip()
    // Wintry sky: pale at the top, soft blue below, with a faint glow behind the bird.
    bfLinear(cg, bfColor(0xF4F8FD), bfColor(0xAFC9E8), from: CGPoint(x: 512, y: 924), to: CGPoint(x: 512, y: 100))
    bfRadial(cg, bfColor(0xFFFFFF, 0.55), bfColor(0xFFFFFF, 0), at: CGPoint(x: 470, y: 600), radius: 420)

    // Design space -> icon space.
    let k: CGFloat = 7.0
    cg.translateBy(x: 512 - 51 * k, y: 512 - 53 * k)
    cg.scaleBy(x: k, y: k)

    // A few quiet snowflakes.
    cg.setFillColor(bfColor(0xFFFFFF, 0.85))
    for (x, y, r) in [(4.0, 84.0, 1.3), (17.0, 100.0, 1.0), (66.0, 98.0, 1.5), (90.0, 88.0, 1.1),
                      (101.0, 70.0, 1.4), (-1.0, 50.0, 1.0), (84.0, 104.0, 0.9), (33.0, 9.0, 1.2),
                      (8.0, 6.0, 0.9), (94.0, 12.0, 1.3), (56.0, 3.0, 0.9)] as [(CGFloat, CGFloat, CGFloat)] {
        cg.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }

    let bird = bfBirdPath()
    let shadow = bfColor(0x173253, 0.22)

    // ---- Bird ----
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -1.0), blur: 2.6, color: shadow)
    cg.beginTransparencyLayer(auxiliaryInfo: nil)
    cg.saveGState()
    cg.addPath(bird); cg.clip()

    // Grey mantle (base colour).
    bfLinear(cg, bfColor(0xA6AFBA), bfColor(0x7D8794), from: bfP(50, 82), to: bfP(66, 40))

    // Rosy-red cheek and breast.
    cg.saveGState()
    let red = CGMutablePath()
    red.move(to: bfP(0, 58)); red.addLine(to: bfP(30, 60))
    red.addCurve(to: bfP(60, 50), control1: bfP(42, 62), control2: bfP(54, 58))
    red.addCurve(to: bfP(71, 37), control1: bfP(65, 45), control2: bfP(69, 40))
    red.addLine(to: bfP(71, 0)); red.addLine(to: bfP(0, 0)); red.closeSubpath()
    cg.addPath(red); cg.clip()
    bfLinear(cg, bfColor(0xF27A68), bfColor(0xD6404D), from: bfP(30, 60), to: bfP(52, 28))
    bfRadial(cg, bfColor(0xFFFFFF, 0.16), bfColor(0xFFFFFF, 0), at: bfP(34, 50), radius: 14)
    cg.restoreGState()

    // White rump / vent.
    cg.setFillColor(bfColor(0xF3F5F8))
    cg.fillEllipse(in: CGRect(x: 72, y: 45.5, width: 9, height: 9))
    cg.fillEllipse(in: CGRect(x: 64.5, y: 32, width: 8, height: 8))

    // Black tail (exactly the region kept solid in the glyph's outline state).
    cg.addPath(bfTailRegion()); cg.setFillColor(bfColor(0x24272D)); cg.fillPath()

    // Folded wing: black with a pale wing bar.
    let wing = CGMutablePath()
    wing.move(to: bfP(44, 61))
    wing.addCurve(to: bfP(56, 68.5), control1: bfP(46.5, 65), control2: bfP(51, 68.2))
    wing.addCurve(to: bfP(71, 58), control1: bfP(62, 68.8), control2: bfP(68, 63.5))
    wing.addCurve(to: bfP(83, 42), control1: bfP(74.5, 51.5), control2: bfP(79.5, 45.5))
    wing.addCurve(to: bfP(66, 44), control1: bfP(77, 41.5), control2: bfP(70, 42))
    wing.addCurve(to: bfP(44, 61), control1: bfP(61, 53), control2: bfP(53, 60))
    wing.closeSubpath()
    cg.saveGState()
    cg.addPath(wing); cg.clip()
    bfLinear(cg, bfColor(0x30343C), bfColor(0x1D2025), from: bfP(52, 66), to: bfP(76, 44))
    let bar = CGMutablePath()
    bar.move(to: bfP(45, 60)); bar.addCurve(to: bfP(78, 47), control1: bfP(54, 63.5), control2: bfP(67, 58.5))
    cg.addPath(bar); cg.setLineWidth(4.2); cg.setStrokeColor(bfColor(0xE4E8EE)); cg.strokePath()
    cg.restoreGState()

    // Black cap and chin.
    let cap = CGMutablePath()
    cap.move(to: bfP(0, 50)); cap.addLine(to: bfP(22, 52.5))
    cap.addCurve(to: bfP(30.5, 62.5), control1: bfP(25.5, 56.5), control2: bfP(27.5, 61.5))
    cap.addCurve(to: bfP(41, 65.5), control1: bfP(34, 63.6), control2: bfP(38, 64))
    cap.addCurve(to: bfP(50.5, 80), control1: bfP(45, 68), control2: bfP(49, 74))
    cap.addLine(to: bfP(52, 100)); cap.addLine(to: bfP(0, 100)); cap.closeSubpath()
    cg.saveGState()
    cg.addPath(cap); cg.clip()
    bfLinear(cg, bfColor(0x2C3037), bfColor(0x17191D), from: bfP(30, 84), to: bfP(30, 54))
    cg.restoreGState()

    // Stubby bill, a shade lighter than the cap so it still reads.
    cg.addPath(bfPolyPath([bfP(0, 40), bfP(24.2, 54.5), bfP(22.6, 72), bfP(0, 80)]))
    cg.setFillColor(bfColor(0x454A53)); cg.fillPath()
    cg.restoreGState() // silhouette clip

    // Eye with a catchlight.
    cg.setFillColor(bfColor(0x050608))
    cg.fillEllipse(in: CGRect(x: bfEye.x - 2.7, y: bfEye.y - 2.7, width: 5.4, height: 5.4))
    cg.setFillColor(bfColor(0xFFFFFF, 0.92))
    cg.fillEllipse(in: CGRect(x: bfEye.x - 1.7, y: bfEye.y + 0.2, width: 1.6, height: 1.6))

    cg.endTransparencyLayer()
    cg.restoreGState()

    // ---- Branch, in front of the belly (same perch line as the glyph) ----
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -0.8), blur: 2, color: shadow)
    cg.beginTransparencyLayer(auxiliaryInfo: nil)
    let branch = CGMutablePath()          // tapered limb entering from the left
    branch.move(to: bfP(-20, 26.2))
    branch.addCurve(to: bfP(94, 24.2), control1: bfP(20, 25.8), control2: bfP(60, 25.4))
    branch.addCurve(to: bfP(94, 21.8), control1: bfP(95.6, 24), control2: bfP(95.6, 22))
    branch.addCurve(to: bfP(-20, 19.6), control1: bfP(60, 20.8), control2: bfP(20, 19.8))
    branch.closeSubpath()
    let twig = CGMutablePath()            // small side shoot with a bud
    twig.move(to: bfP(12, 24)); twig.addQuadCurve(to: bfP(3, 32.5), control: bfP(6.5, 26.5))
    cg.saveGState()
    cg.addPath(twig); cg.setLineWidth(2.2); cg.setLineCap(.round)
    cg.setStrokeColor(bfColor(0x6A4F40)); cg.strokePath()
    cg.restoreGState()
    cg.saveGState()
    cg.addPath(branch); cg.clip()
    bfLinear(cg, bfColor(0x7A5D4B), bfColor(0x553E31), from: bfP(0, 26), to: bfP(0, 20))
    cg.restoreGState()
    // Snow resting on the branch.
    cg.setFillColor(bfColor(0xFFFFFF))
    let snow = CGMutablePath()
    snow.move(to: bfP(-12, 25.7))
    snow.addCurve(to: bfP(22, 25.5), control1: bfP(-2, 29.2), control2: bfP(12, 29.0))
    snow.addLine(to: bfP(-12, 24.6)); snow.closeSubpath()
    snow.move(to: bfP(64, 25.2))
    snow.addCurve(to: bfP(88, 24.5), control1: bfP(71, 28.0), control2: bfP(82, 27.6))
    snow.addLine(to: bfP(64, 24.3)); snow.closeSubpath()
    cg.addPath(snow); cg.fillPath()
    cg.endTransparencyLayer()
    cg.restoreGState()

    cg.restoreGState() // tile clip
    cg.restoreGState()
}

private func bfPolyPath(_ pts: [CGPoint]) -> CGPath {
    let p = CGMutablePath(); p.addLines(between: pts); p.closeSubpath(); return p
}
