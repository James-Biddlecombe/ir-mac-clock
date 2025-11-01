#!/usr/bin/env swift

import AppKit
import Foundation

// Create a nice clock icon for the app
func createAppIcon() -> NSImage {
    let size: CGFloat = 512
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    
    // Draw gradient background
    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    let gradient = NSGradient(colors: [
        NSColor(red: 0.3, green: 0.5, blue: 0.8, alpha: 1.0),
        NSColor(red: 0.2, green: 0.4, blue: 0.7, alpha: 1.0)
    ])
    gradient?.draw(in: rect, angle: 135)
    
    // Draw outer circle with shadow effect
    let padding: CGFloat = 40
    let clockRect = NSRect(x: padding, y: padding, width: size - (padding * 2), height: size - (padding * 2))
    
    // Shadow circle
    let shadowRect = NSRect(x: padding + 5, y: padding - 5, width: clockRect.width, height: clockRect.height)
    let shadowPath = NSBezierPath(ovalIn: shadowRect)
    NSColor.black.withAlphaComponent(0.3).setFill()
    shadowPath.fill()
    
    // Main clock circle
    let clockPath = NSBezierPath(ovalIn: clockRect)
    NSColor.white.setFill()
    clockPath.fill()
    
    // Clock border
    clockPath.lineWidth = 8
    NSColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0).setStroke()
    clockPath.stroke()
    
    let center = NSPoint(x: size / 2, y: size / 2)
    let radius = clockRect.width / 2
    
    // Draw hour markers (12, 3, 6, 9)
    for i in 0..<12 {
        let angle = CGFloat(i) * (2 * .pi / 12) - .pi / 2
        let startRadius = radius - 30
        let endRadius = radius - 15
        let startX = center.x + cos(angle) * startRadius
        let startY = center.y + sin(angle) * startRadius
        let endX = center.x + cos(angle) * endRadius
        let endY = center.y + sin(angle) * endRadius
        
        let marker = NSBezierPath()
        marker.move(to: NSPoint(x: startX, y: startY))
        marker.line(to: NSPoint(x: endX, y: endY))
        marker.lineWidth = i % 3 == 0 ? 6 : 3
        NSColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0).setStroke()
        marker.stroke()
    }
    
    // Draw center dot
    let centerDot = NSBezierPath(ovalIn: NSRect(
        x: center.x - 8, y: center.y - 8,
        width: 16, height: 16
    ))
    NSColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0).setFill()
    centerDot.fill()
    
    // Draw hour hand (pointing to 3 o'clock) - shorter, thicker
    let hourAngle: CGFloat = 0.0 // 3 o'clock = 0 radians
    let hourLength = radius * 0.5
    let hourPath = NSBezierPath()
    hourPath.move(to: center)
    hourPath.line(to: NSPoint(
        x: center.x + cos(hourAngle) * hourLength,
        y: center.y + sin(hourAngle) * hourLength
    ))
    hourPath.lineWidth = 14
    hourPath.lineCapStyle = .round
    NSColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0).setStroke()
    hourPath.stroke()
    
    // Draw minute hand (pointing to 12 o'clock) - longer, thinner
    let minuteAngle = -CGFloat.pi / 2 // 12 o'clock
    let minuteLength = radius * 0.7
    let minutePath = NSBezierPath()
    minutePath.move(to: center)
    minutePath.line(to: NSPoint(
        x: center.x + cos(minuteAngle) * minuteLength,
        y: center.y + sin(minuteAngle) * minuteLength
    ))
    minutePath.lineWidth = 10
    minutePath.lineCapStyle = .round
    NSColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0).setStroke()
    minutePath.stroke()
    
    image.unlockFocus()
    return image
}

// Generate icon file
let icon = createAppIcon()

// Save as PNG
if let tiffData = icon.tiffRepresentation,
   let bitmapImage = NSBitmapImageRep(data: tiffData),
   let pngData = bitmapImage.representation(using: .png, properties: [:]) {
    let filePath = "AppIcon.png"
    try? pngData.write(to: URL(fileURLWithPath: filePath))
    print("Created \(filePath)")
}

