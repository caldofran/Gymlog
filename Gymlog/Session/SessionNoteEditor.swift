import SwiftUI
import UIKit

struct SessionNoteEditor: UIViewRepresentable {
    let text: String
    let editing: Editing
    let onChange: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onChange: onChange)
    }

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.backgroundColor = .clear
        view.font = .preferredFont(forTextStyle: .body)
        view.adjustsFontForContentSizeCategory = true
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.accessibilityIdentifier = "session-note"
        view.accessibilityLabel = "Nota de la sesión (opcional)"
        view.text = text
        view.delegate = context.coordinator
        context.coordinator.installPlaceholder(in: view)
        editing.textView = view
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.onChange = onChange
        if !view.isFirstResponder, view.text != text {
            view.text = text
        }
        context.coordinator.updatePlaceholder(in: view)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView view: UITextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite else { return nil }
        let lineHeight = (view.font ?? .preferredFont(forTextStyle: .body)).lineHeight
        let proposal = CGSize(width: width, height: .greatestFiniteMagnitude)
        let height = max(view.sizeThatFits(proposal).height, context.coordinator.placeholderHeight(fitting: proposal))
        return CGSize(width: width, height: min(max(height, 2 * lineHeight), 6 * lineHeight).rounded(.up))
    }

    @MainActor
    final class Editing {
        weak var textView: UITextView?

        func endEditing() -> String? {
            guard let textView else { return nil }
            if textView.markedTextRange != nil { textView.unmarkText() }
            textView.resignFirstResponder()
            return textView.text ?? ""
        }
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
        var onChange: (String) -> Void
        private let placeholder = UILabel()

        init(onChange: @escaping (String) -> Void) {
            self.onChange = onChange
        }

        func installPlaceholder(in view: UITextView) {
            placeholder.text = view.accessibilityLabel
            placeholder.font = view.font
            placeholder.adjustsFontForContentSizeCategory = true
            placeholder.textColor = .placeholderText
            placeholder.numberOfLines = 0
            placeholder.isAccessibilityElement = false
            placeholder.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(placeholder)
            NSLayoutConstraint.activate([
                placeholder.topAnchor.constraint(equalTo: view.frameLayoutGuide.topAnchor),
                placeholder.leadingAnchor.constraint(equalTo: view.frameLayoutGuide.leadingAnchor),
                placeholder.trailingAnchor.constraint(equalTo: view.frameLayoutGuide.trailingAnchor),
            ])
            updatePlaceholder(in: view)
        }

        func updatePlaceholder(in view: UITextView) {
            placeholder.isHidden = view.isFirstResponder || !(view.text ?? "").isEmpty
        }

        func placeholderHeight(fitting size: CGSize) -> CGFloat {
            placeholder.isHidden ? 0 : placeholder.sizeThatFits(size).height
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            updatePlaceholder(in: textView)
        }

        func textViewDidChange(_ textView: UITextView) {
            publishText(in: textView)
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            publishText(in: textView)
        }

        private func publishText(in view: UITextView) {
            updatePlaceholder(in: view)
            view.invalidateIntrinsicContentSize()
            onChange(view.text ?? "")
        }
    }
}
