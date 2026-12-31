import DuoCoverKit
import SwiftUI

@main
struct CoverDemoApp: App {
    var body: some Scene {
        WindowGroup { Scoreboard() }
    }
}

struct Scoreboard: View {
    @State private var session = DuoCoverSession()
    @State private var enabled = false
    @State private var score = 0

    var body: some View {
        NavigationStack {
            Form {
                Section("Preview") {
                    ScoreCard(score: score)
                        .aspectRatio(466.0 / 678, contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: 300)
                    Stepper("Score: \\(score)", value: $score, in: 0...999)
                }
                Section {
                    if #available(iOS 27.1, *) {
                        Toggle("Show score on cover", isOn: $enabled)
                        LabeledContent("Camera", value: session.status.label)
                        LabeledContent("Accessory", value: session.isAccessoryAvailable ? "Available" : "Waiting")
                    } else {
                        Text("Preview only. The cover needs an iPhone Duo on iOS 27.1 or later.")
                    }
                } footer: {
                    Text("The unfolded cover uses the rear camera while this app is visible. Only the score goes outside.")
                }
            }
            .navigationTitle("Cover Demo")
        }
        .duoCover(session, enabled: enabled) { ScoreCard(score: score) }
    }
}

struct ScoreCard: View {
    let score: Int
    var body: some View {
        VStack {
            Text("SCORE").tracking(4).foregroundStyle(.mint)
            Text(score, format: .number)
                .font(.system(size: 120, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.25)
                .lineLimit(1)
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
    }
}
