import SwiftUI

struct ReviewCard: View {
    @Environment(\.appLanguage) private var language
    let review: Review
    var preview = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(verbatim: review.author?.nonBlank ?? language.text("Anonymous"))
                .font(.headline)
            if let date = language.date(review.createdAt.map { String($0.prefix(10)) }) {
                Text(verbatim: date).font(.caption).foregroundStyle(.secondary)
            }
            if let score = review.authorDetails?.rating { ScoreView(value: score) }
            if let content = review.content?.nonBlank {
                if preview {
                    Text(verbatim: content).font(.subheadline).lineLimit(4)
                } else {
                    Text(verbatim: content).font(.subheadline).textSelection(.enabled)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .theaterPanel(corner: 16)
    }
}
