import AppKit
import SwiftUI

/// Template artwork for the system menu, in a fixed 28 x 20 point box.
/// Six paw beats follow the owner-supplied reference at ~90 ms per pose.
enum StatusTurtle {
  static let interval: TimeInterval = 0.092
  static let count = 6
  static func frame(_ n: Int, scale: Int = 3) -> CGImage {
    let width = 28 * scale
    let height = 20 * scale
    let c = CGContext(
      data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: 0, y: CGFloat(height))
    c.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
    c.setLineCap(.round)
    c.setLineJoin(.round)
    c.setFillColor(gray: 0, alpha: 1)
    c.setStrokeColor(gray: 0, alpha: 1)
    let asleep = n < 0
    let k = max(0, n) % count
    let swing: CGFloat = [0, -0.9, -1.85, -0.45, 1.1, 1.95][k]
    let rise: CGFloat = [0, 0.55, 0.95, 0, 0, 0][k]
    let opposite: CGFloat = [0, 0, 0, 0, 0.55, 0.95][k]
    func circle(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
      c.fillEllipse(in: CGRect(x: x, y: y, width: w, height: h))
    }
    func segment(_ x: CGFloat, _ y: CGFloat, _ xx: CGFloat, _ yy: CGFloat, _ line: CGFloat) {
      c.setLineWidth(line)
      c.move(to: CGPoint(x: x, y: y))
      c.addLine(to: CGPoint(x: xx, y: yy))
      c.strokePath()
    }
    if asleep { c.translateBy(x: 0, y: 1) }
    // Far feet, then near feet. Each one picks up before reaching forward.
    if !asleep {
      segment(13, 13, 13 + swing, 16.3 - opposite, 2.5)
      segment(20, 13, 19 - swing, 16.3 - rise, 2.5)
    }
    segment(11, 13, asleep ? 8.5 : 9.8 - swing, asleep ? 15 : 16.55 - rise, 3.6)
    segment(22, 13, asleep ? 23.5 : 22.3 + swing, asleep ? 15 : 16.55 - opposite, 3.6)
    // Domed shell with a low turned-up lip and a small tail.
    c.beginPath()
    c.move(to: CGPoint(x: 6, y: 13))
    c.addCurve(
      to: CGPoint(x: 25.6, y: 11.8), control1: CGPoint(x: 6.7, y: -0.8),
      control2: CGPoint(x: 23.7, y: -2.9))
    c.addLine(to: CGPoint(x: 27.3, y: 11.7))
    c.addQuadCurve(to: CGPoint(x: 6, y: 13), control: CGPoint(x: 26, y: 17.6))
    c.fillPath()
    c.setBlendMode(.clear)
    c.setLineWidth(1.05)
    c.move(to: CGPoint(x: 9, y: 11))
    c.addQuadCurve(to: CGPoint(x: 25.6, y: 11.7), control: CGPoint(x: 17, y: 13.8))
    c.strokePath()
    c.move(to: CGPoint(x: 10.8, y: 3))
    c.addLine(to: CGPoint(x: 14.5, y: 6))
    c.addLine(to: CGPoint(x: 19.5, y: 5.6))
    c.addLine(to: CGPoint(x: 21, y: 2))
    c.move(to: CGPoint(x: 14.5, y: 6))
    c.addLine(to: CGPoint(x: 12, y: 12))
    c.move(to: CGPoint(x: 19.5, y: 5.6))
    c.addLine(to: CGPoint(x: 22.4, y: 12))
    c.strokePath()
    c.translateBy(x: asleep ? 1 : 0, y: asleep ? 4 : 0)
    circle(-0.4, 3.6, 12.7, 10.4)
    c.setBlendMode(.normal)
    circle(0.6, 4.65, 10.65, 8.35)
    c.setBlendMode(.clear)
    if asleep {
      c.move(to: CGPoint(x: 3, y: 8.3))
      c.addQuadCurve(to: CGPoint(x: 6, y: 8.3), control: CGPoint(x: 4.5, y: 10.2))
      c.strokePath()
    } else {
      circle(3.1, 7.1, 2.2, 2.3)
    }
    return c.makeImage()!
  }
  static func symbol(_ frameNumber: Int) -> NSImage {
    let result = NSImage(cgImage: frame(frameNumber), size: NSSize(width: 25.2, height: 18))
    result.isTemplate = true
    result.accessibilityDescription = frameNumber < 0 ? "Dialed, resting" : "Dialed, in use"
    return result
  }
}

@MainActor final class MenuMotion {
  private let frames = (0..<StatusTurtle.count).map { StatusTurtle.symbol($0) }
  private let resting = StatusTurtle.symbol(-1)
  private weak var button: NSStatusBarButton?
  private var timer: Timer?
  private var index = 0
  private var active = false
  private var reduce = false
  var isPlaying: Bool { timer != nil }
  func update(_ target: NSStatusBarButton?, inUse: Bool, motion: Bool) {
    let limited = !motion || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    guard
      target !== button || active != inUse || limited != reduce || (target == nil && timer != nil)
    else { return }
    timer?.invalidate()
    timer = nil
    button = target
    active = inUse
    reduce = limited
    index = 0
    guard let target else { return }
    target.image = inUse ? frames[0] : resting
    target.toolTip = inUse ? "Dialed · In use" : "Dialed"
    guard inUse && !limited else { return }
    let clock = Timer(timeInterval: StatusTurtle.interval, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated {
        guard let self else { return }
        self.index = (self.index + 1) % self.frames.count
        self.button?.image = self.frames[self.index]
      }
    }
    clock.tolerance = 0.01
    RunLoop.main.add(clock, forMode: .common)
    timer = clock
  }
  deinit { timer?.invalidate() }
}
