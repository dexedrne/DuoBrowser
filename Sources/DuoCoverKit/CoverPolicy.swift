import Foundation

enum CoverPolicy {
    enum Phase { case active, inactive, background }

    static func needsCamera(enabled: Bool, unfolded: Bool, phase: Phase,
                            multitasking: Bool, running: Bool) -> Bool {
        guard enabled, unfolded else { return false }
        switch phase {
        case .active: return true
        case .inactive: return multitasking && running
        case .background: return false
        }
    }

    static func angle(x: CGFloat, y: CGFloat) -> CGFloat {
        let quarter = CGFloat.pi / 2
        return (atan2(y, x) / quarter).rounded() * quarter
    }
}
