import SwiftUI

struct NumericFieldLabeledContentStyle: LabeledContentStyle {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var valueWidth: CGFloat = 88

    func makeBody(configuration: Configuration) -> some View {
        let label = configuration.label
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                label
                configuration.content
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                label.frame(maxWidth: .infinity, alignment: .leading)
                configuration.content.frame(width: valueWidth, alignment: .leading)
            }
        }
    }
}
