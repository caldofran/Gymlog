import SwiftUI

struct FinishedSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @State var session: TrainingSession
    let store: TrainingStore
    let now: () -> Date
    let onChange: () -> Void
    @State private var showCorrection = false
    @State private var confirmDeletion = false
    @State private var deletionError = false

    var body: some View {
        SessionSummaryView(session: session, store: store, now: now, onChange: onChange)
            .toolbar {
                Menu("Acciones de sesión", systemImage: "ellipsis.circle") {
                    Button("Corregir sesión", systemImage: "pencil") { showCorrection = true }
                    Button("Eliminar sesión", systemImage: "trash", role: .destructive) { confirmDeletion = true }
                }
            }
            .sheet(isPresented: $showCorrection) {
                SessionCorrectionView(session: $session, store: store, onSave: onChange)
            }
            .alert("¿Eliminar la sesión?", isPresented: $confirmDeletion) {
                Button("Cancelar", role: .cancel) {}
                Button("Eliminar", role: .destructive, action: delete)
            } message: {
                Text("Se eliminarán las series y la nota de esta sesión.")
            }
            .alert("No se pudo eliminar la sesión", isPresented: $deletionError) {
                Button("Aceptar", role: .cancel) {}
            }
    }

    private func delete() {
        do {
            try store.deleteFinishedSession(sessionID: session.id)
            dismiss()
            onChange()
        } catch {
            deletionError = true
        }
    }
}
