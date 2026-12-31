import DuoCoverKit
import SwiftUI

/// Add as a child above an existing UIKit game. Only the score crosses to the cover.
@MainActor
final class UIKitScoreOverlay {
    @MainActor @Observable final class Model {
        let session = DuoCoverSession()
        var enabled = false
        var score = 0
    }

    private struct Layer: View {
        let model: Model
        var body: some View {
            Color.clear.duoCover(model.session, enabled: model.enabled) {
                ScoreCard(score: model.score)
            }
        }
    }

    private let model = Model()
    private let host: UIHostingController<Layer>

    init(in parent: UIViewController) {
        host = UIHostingController(rootView: Layer(model: model))
        parent.addChild(host)
        host.view.backgroundColor = .clear
        host.view.isUserInteractionEnabled = false
        host.view.frame = parent.view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        parent.view.addSubview(host.view)
        host.didMove(toParent: parent)
    }

    func update(score: Int, enabled: Bool) {
        model.score = score
        model.enabled = enabled
    }

    func remove() {
        model.enabled = false
        host.willMove(toParent: nil)
        host.view.removeFromSuperview()
        host.removeFromParent()
    }
}
