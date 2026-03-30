//
//  AppleLoginAnimation.swift
//  iCloudLoginAnimation
//
//  Created by Aadish Jain on 30/03/26.
//

import SwiftUI
import SpriteKit

public struct AppleLoginAnimation: View {
    public let logo: String
    public let images: [String]
    
    public init(logo: String, images: [String]) {
        self.logo = logo
        self.images = images
    }
    
    public var body: some View {
        ZStack {
            _OrbitView(images: images)
            
            Image(logo)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 60, height: 60)
                .offset(y: -5)
        }
        .ignoresSafeArea()
    }
}

private struct _OrbitView: View {
    let images: [String]
    @State private var scene: _OrbitScene?
    
    var body: some View {
        ZStack {
            Color.clear
            
            if let scene {
                SpriteView(scene: scene, options: [.allowsTransparency])
            }
        }
        .onAppear {
            let s = _OrbitScene(size: UIScreen.main.bounds.size)
            s.images = images
            s.scaleMode = .resizeFill
            scene = s
        }
    }
}

private class _OrbitScene: SKScene {
    
    var images: [String] = []
    private let dotsPerCircle = 23
    private let numCircles = 4
    private let container = SKNode()
    private var outerDots: [SKShapeNode] = []
    private var originalPositions: [CGPoint] = []
    private var nextIndex = 0
    private let gradient: [(angle: CGFloat, color: SKColor)] = [
        (0,            SKColor(red: 185/255, green:  88/255, blue: 217/255, alpha: 1)), // purple
        (.pi / 2,      SKColor(red: 236/255, green: 103/255, blue: 124/255, alpha: 1)), // pink
        (.pi,          SKColor(red: 233/255, green: 188/255, blue: 158/255, alpha: 1)), // orange
        (3 * .pi / 2,  SKColor(red: 116/255, green: 190/255, blue: 246/255, alpha: 1)), // blue
        (2 * .pi,      SKColor(red: 185/255, green:  88/255, blue: 217/255, alpha: 1)), // purple wrap
    ]
    
    override func didMove(to view: SKView) {
        backgroundColor = .clear
        physicsWorld.gravity = .zero
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        
        addChild(container)
        buildCircles()
        startRotation()
        animateNextIcon()
    }
    
    private func buildCircles() {
        let circles = makeCircleDescriptors()
        var angleOffset: CGFloat = 0
        let step = Int(round(Double(dotsPerCircle) / Double(images.count)))
        
        for (ci, circle) in circles.enumerated() {
            for di in 0..<dotsPerCircle {
                var angle = (2 * .pi / CGFloat(dotsPerCircle) * CGFloat(di)) + angleOffset
                if angle > 2 * .pi { angle -= 2 * .pi }
                
                let pos = CGPoint(x: circle.radius * cos(angle),
                                  y: circle.radius * sin(angle))
                
                let dot = SKShapeNode(circleOfRadius: circle.size)
                dot.position   = pos
                dot.fillColor  = color(for: angle)
                dot.strokeColor = .clear
                dot.name       = "dot-\(ci)"
                dot.physicsBody = {
                    let pb = SKPhysicsBody(circleOfRadius: circle.size + 3)
                    pb.isDynamic = true
                    pb.affectedByGravity = false
                    return pb
                }()
                
                if ci == 0, di % step == 0, outerDots.count < images.count {
                    let sprite = SKSpriteNode(imageNamed: images[outerDots.count])
                    sprite.size  = CGSize(width: 20, height: 20)
                    sprite.alpha = 0
                    sprite.name  = "sprite"
                    dot.addChild(sprite)
                    outerDots.append(dot)
                }
                
                container.addChild(dot)
                originalPositions.append(pos)
            }
            angleOffset += 0.4
        }
        outerDots.reverse()
    }
    
    private func makeCircleDescriptors() -> [(radius: CGFloat, size: CGFloat)] {
        var dotSize = 4
        var circles: [(CGFloat, CGFloat)] = []
        for i in 0..<numCircles {
            circles.append((CGFloat(75 + i * 15), CGFloat(dotSize)))
            if      i == 0   { dotSize += 2 }
            else if i % 2 == 0   { dotSize += 3 }
            else                 { dotSize -= 1 }
        }
        return circles.reversed()
    }
    
    private func startRotation() {
        container.run(.repeatForever(.rotate(byAngle: -.pi * 2, duration: 10)))
    }
    
    private func animateNextIcon() {
        guard !outerDots.isEmpty else { return }
        let dot = outerDots[nextIndex]
        
        dot.physicsBody = SKPhysicsBody(circleOfRadius: 10)
        dot.physicsBody?.density   = 110
        dot.physicsBody?.isDynamic = false
        
        let popIn = SKAction.run {
            let bounce = SKAction.sequence([
                .scale(to: 4.0 * 1.1, duration: 0.1),
                .scale(to: 4.0,       duration: 0.1),
            ])
            dot.run(bounce)
            dot.childNode(withName: "sprite")?.alpha = 1
        }
        
        let hold = SKAction.wait(forDuration: 1)
        
        let shrink = SKAction.run {
            let scale = SKAction.scale(to: 1.0, duration: 0.6)
            scale.timingFunction = { t in t * t }
            dot.run(scale)
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                let fade = SKAction.fadeAlpha(to: 0, duration: 0.1)
                dot.childNode(withName: "sprite")?.run(fade)
            }
            
            for (i, node) in self.container.children.enumerated()
            where !node.position.isApprox(self.originalPositions[i]) {
                let move = SKAction.move(to: self.originalPositions[i], duration: 0.6)
                move.timingFunction = { t in t * t }
                node.run(move)
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                self.nextIndex = (self.nextIndex + 1) % self.outerDots.count
                self.animateNextIcon()
            }
        }
        
        dot.run(.sequence([popIn, hold, shrink])) {
            dot.physicsBody?.isDynamic = true
        }
    }
    
    override func update(_ currentTime: TimeInterval) {
        for case let dot as SKShapeNode in container.children {
            var angle = atan2(
                container.convert(dot.position, to: self).y,
                container.convert(dot.position, to: self).x
            )
            if angle < 0 { angle += 2 * .pi }
            dot.fillColor = color(for: angle)
        }
        if !outerDots.isEmpty {
            outerDots[nextIndex].zRotation = -container.zRotation
        }
    }
    
    private func color(for angle: CGFloat) -> SKColor {
        var a = angle.truncatingRemainder(dividingBy: 2 * .pi)
        if a < 0 { a += 2 * .pi }
        
        guard let si = gradient.lastIndex(where: { $0.angle <= a }) else { return gradient[0].color }
        if si >= gradient.count - 1 { return gradient.last!.color }
        
        let s = gradient[si], e = gradient[si + 1]
        let t = (a - s.angle) / (e.angle - s.angle)
        
        func lerp(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * t }
        
        let sr = s.color.rgba, er = e.color.rgba
        return UIColor(red: lerp(sr.r, er.r), green: lerp(sr.g, er.g),
                       blue: lerp(sr.b, er.b), alpha: 1)
    }
}

private extension CGPoint {
    func isApprox(_ other: CGPoint, delta: CGFloat = 0.01) -> Bool {
        abs(x - other.x) < delta && abs(y - other.y) < delta
    }
}

private extension UIColor {
    var rgba: (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return (r, g, b, a)
    }
}

#Preview {
    AppleLoginAnimation(
        logo: "apple",
        images: ["messages", "app-store", "find-my", "music",
                 "cloud", "files", "wallet", "photos"]
    )
}
