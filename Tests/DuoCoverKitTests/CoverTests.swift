import Foundation
import Testing
@testable import DuoCoverKit

@Test func cameraLifecycle() {
    for enabled in [true, false] {
        for unfolded in [true, false] {
            for multitasking in [true, false] {
                for running in [true, false] {
                    func allowed(_ phase: CoverPolicy.Phase) -> Bool {
                        CoverPolicy.needsCamera(enabled: enabled, unfolded: unfolded, phase: phase,
                                                multitasking: multitasking, running: running)
                    }
                    #expect(!allowed(.background))
                    #expect(allowed(.active) == (enabled && unfolded))
                    #expect(allowed(.inactive) == (enabled && unfolded && multitasking && running))
                }
            }
        }
    }
}

@Test func portraitAlignment() {
    for turn in -2...2 {
        let expected = CGFloat(turn) * .pi / 2
        let angle = CoverPolicy.angle(x: cos(expected + 0.02), y: sin(expected + 0.02))
        #expect(abs(cos(angle) - cos(expected)) < 0.0001)
        #expect(abs(sin(angle) - sin(expected)) < 0.0001)
    }
}
