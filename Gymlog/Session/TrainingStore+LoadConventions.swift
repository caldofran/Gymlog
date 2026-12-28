import Foundation
import SwiftData

@Model
final class StoredLoadConvention {
    @Attribute(.unique) var variantID: UUID
    var value: LoadConvention

    init(variantID: UUID, value: LoadConvention) {
        self.variantID = variantID
        self.value = value
    }
}

extension TrainingStore {
    func loadConvention(for variant: ExerciseVariant) throws -> LoadConvention? {
        if let convention = variant.loadConvention { return convention }
        let id = variant.id
        var descriptor = FetchDescriptor<StoredLoadConvention>(predicate: #Predicate { $0.variantID == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first?.value
    }

    func chooseLoadConvention(
        _ convention: LoadConvention, exerciseID: UUID, sessionID: UUID
    ) throws -> TrainingSession {
        guard let session = try openSession(), session.id == sessionID else { throw SessionError.sessionUnavailable }
        guard let variant = session.exercises.first(where: { $0.id == exerciseID })?.prescription.variant else {
            throw SessionError.seriesUnavailable
        }
        guard variant.mode.usesLoad else { throw SessionError.wrongSeriesMode }
        if let existing = try loadConvention(for: variant) {
            guard existing == convention else { throw SessionError.loadConventionLocked }
            return session
        }
        try context.transaction {
            context.insert(StoredLoadConvention(variantID: variant.id, value: convention))
        }
        return session
    }

    func requiredLoadConvention(for variant: ExerciseVariant) throws -> LoadConvention? {
        guard variant.mode.usesLoad else { return nil }
        guard let convention = try loadConvention(for: variant) else { throw SessionError.loadConventionRequired }
        return convention
    }
}
