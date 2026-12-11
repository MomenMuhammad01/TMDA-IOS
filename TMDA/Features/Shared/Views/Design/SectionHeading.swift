import SwiftUI

struct SectionHeading<Accessory: View>: View {
    let title: String
    @ViewBuilder var accessory: Accessory

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                heading
                Spacer(minLength: 12)
                accessory
            }
            VStack(alignment: .leading, spacing: 8) {
                heading
                accessory
            }
        }
    }

    private var heading: some View {
        HStack(spacing: 9) {
            Capsule()
                .fill(Theater.accent)
                .frame(width: 3, height: 22)
                .shadow(color: Theater.brightCyan.opacity(0.63), radius: 9)
                .accessibilityHidden(true)
            Text(verbatim: title)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .accessibilityAddTraits(.isHeader)
        }
    }
}

extension SectionHeading where Accessory == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}
