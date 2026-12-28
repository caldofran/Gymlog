import SwiftUI

struct PlanDraftReviewView: View {
    let review: PlanDraftReview
    let onActivate: (PlanDraftReview, [PlanDraftConflict.ID: PlanDraftChoice]) -> Void

    @State private var choices: [PlanDraftConflict.ID: PlanDraftChoice] = [:]

    var body: some View {
        List {
            ForEach(review.conflicts) { conflict in
                Section {
                    choice(.active, title: "Rutina activa", value: conflict.activeValue, conflict: conflict)
                    choice(.draft, title: "Borrador", value: conflict.draftValue, conflict: conflict)
                } header: {
                    Text("\(conflict.location) · \(conflict.id.field.rawValue)")
                }
            }
            if !review.compatibleChanges.isEmpty {
                Section("Cambios compatibles") {
                    ForEach(review.compatibleChanges) { change in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(change.location) · \(change.id.field.rawValue)")
                                .font(.subheadline)
                            Text(change.value)
                        }
                    }
                }
            }
            Section {
                Button("Activar borrador") { onActivate(review, choices) }
                    .disabled(review.conflicts.contains { choices[$0.id] == nil })
            }
        }
        .navigationTitle("Revisar activación")
    }

    private func choice(
        _ choice: PlanDraftChoice, title: String, value: String, conflict: PlanDraftConflict
    ) -> some View {
        Button {
            choices[conflict.id] = choice
        } label: {
            HStack {
                Text(title)
                Spacer()
                Text(value)
                if choices[conflict.id] == choice {
                    Image(systemName: "checkmark")
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .accessibilityAddTraits(choices[conflict.id] == choice ? .isSelected : [])
        .accessibilityIdentifier(choice == .active ? "draft-choice-active" : "draft-choice-draft")
    }
}
