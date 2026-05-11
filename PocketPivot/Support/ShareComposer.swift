import LinkPresentation
import SwiftUI
import UIKit

enum ShareSource: String {
    case primaryCTA
    case dailyCard
    case gameOver
}

struct ShareCardModel {
    let eyebrow: String
    let title: String
    let subtitle: String
    let scoreLabel: String
    let turnsLabel: String
    let comboLabel: String
    let rankLabel: String?
    let footer: String
}

struct SharePayload: Identifiable {
    let id = UUID()
    let source: ShareSource
    let title: String
    let subject: String
    let message: String
    let cardModel: ShareCardModel
    let cardImage: UIImage?
}

@MainActor
enum ShareComposer {
    static func makePayload(
        mode: GameMode,
        seedLabel: String,
        score: Int,
        turns: Int,
        surfacedBest: Int,
        combo: Int,
        projectedRank: Int?,
        isGameOver: Bool,
        source: ShareSource
    ) -> SharePayload {
        if mode == .daily {
            let finishLine = isGameOver ? "I locked the board" : "I am still alive on the board"
            let bestLine = surfacedBest > score
                ? "My top local run today is \(surfacedBest)."
                : "This is my top local run today."
            let rankLine = projectedRank.map { $0 == 1 ? "This run is pacing for my local #1." : "This run is pacing for local #\($0)." }
            let cardModel = ShareCardModel(
                eyebrow: "Daily \(seedLabel)",
                title: "Pocket Pivot",
                subtitle: finishLine,
                scoreLabel: "\(score) pts",
                turnsLabel: "\(turns) turns",
                comboLabel: "x\(combo) combo",
                rankLabel: projectedRank.map { "#\($0) local pace" },
                footer: "Same seed for everyone today. Beat it before midnight."
            )
            return SharePayload(
                source: source,
                title: "Pocket Pivot Daily \(seedLabel)",
                subject: "Pocket Pivot Daily \(seedLabel)",
                message: """
                Pocket Pivot Daily \(seedLabel)
                \(finishLine) with \(score) points in \(turns) turns.
                \(bestLine)
                \(rankLine ?? "")
                Can you beat this seed before midnight?
                """,
                cardModel: cardModel,
                cardImage: renderCard(model: cardModel)
            )
        }

        let finishLine = isGameOver ? "My board finally locked" : "I am still extending this run"
        let rankLine = projectedRank.map { $0 == 1 ? "This run is pacing for my local #1." : "This run is pacing for local #\($0)." }
        let cardModel = ShareCardModel(
            eyebrow: "Arcade Run",
            title: "Pocket Pivot",
            subtitle: finishLine,
            scoreLabel: "\(score) pts",
            turnsLabel: "\(turns) turns",
            comboLabel: "x\(combo) combo",
            rankLabel: projectedRank.map { "#\($0) local pace" },
            footer: "Short rounds, big rescues, one more run energy."
        )
        return SharePayload(
            source: source,
            title: "Pocket Pivot Arcade Challenge",
            subject: "Pocket Pivot Arcade Challenge",
            message: """
            Pocket Pivot Arcade
            \(finishLine) at \(score) points in \(turns) turns with a live combo of x\(combo).
            Best run on this device: \(surfacedBest).
            \(rankLine ?? "")
            Beat this score.
            """,
            cardModel: cardModel,
            cardImage: renderCard(model: cardModel)
        )
    }

    private static func renderCard(model: ShareCardModel) -> UIImage? {
        let renderer = ImageRenderer(
            content: ShareResultCardView(model: model)
                .frame(width: 680, height: 760)
        )
        renderer.scale = 3
        return renderer.uiImage
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let payload: SharePayload
    let onComplete: (Bool, String?) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        var activityItems: [Any] = [ShareItemSource(payload: payload)]
        if let cardImage = payload.cardImage {
            activityItems.append(cardImage)
        }
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: nil
        )
        controller.completionWithItemsHandler = { activityType, completed, _, _ in
            onComplete(completed, activityType?.rawValue)
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

private final class ShareItemSource: NSObject, UIActivityItemSource {
    let payload: SharePayload

    init(payload: SharePayload) {
        self.payload = payload
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        payload.message
    }

    func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
        payload.message
    }

    func activityViewController(_ activityViewController: UIActivityViewController, subjectForActivityType activityType: UIActivity.ActivityType?) -> String {
        payload.subject
    }

    func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = payload.title
        if let cardImage = payload.cardImage {
            metadata.imageProvider = NSItemProvider(object: cardImage)
        }
        return metadata
    }
}
