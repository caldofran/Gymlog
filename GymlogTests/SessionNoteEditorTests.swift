import Foundation
import Testing
import UIKit
@testable import Gymlog

@MainActor
struct SessionNoteEditorTests {
    @Test func finishingUsesTextThatTheEditorHasNotDelivered() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let monday = Date(timeIntervalSince1970: 1_794_816_000)
        let store = try TrainingStore(inMemory: true)
        let session = try store.startToday(on: monday, calendar: calendar)
        let editing = SessionNoteEditor.Editing()
        let textView = UITextView()
        editing.textView = textView
        textView.text = "Prueba manual de prensa"
        #expect(try store.openSession()?.note == "")

        let pendingNote = try #require(editing.endEditing())
        _ = try store.updateNote(pendingNote, sessionID: session.id)
        let finished = try store.finishSession(sessionID: session.id, at: monday, allowPending: true)
        #expect(finished.note == "Prueba manual de prensa")
    }

    @Test func endingEditingUsesTextCommittedWhenTheEditorResignsFocus() {
        let editing = SessionNoteEditor.Editing()
        let view = CommittingTextView()
        view.text = "Prueva manual"
        editing.textView = view

        #expect(editing.endEditing() == "Prueba manual")
    }
}

private final class CommittingTextView: UITextView {
    override func resignFirstResponder() -> Bool {
        text = "Prueba manual"
        return super.resignFirstResponder()
    }
}
