import Foundation
import SwiftData

@Model
final class StoredPlanVersion {
    @Attribute(.unique) var id: UUID
    var payload: Data

    init(_ version: PlanVersion) throws {
        id = version.id
        payload = try JSONEncoder().encode(version)
    }

    func version() throws -> PlanVersion {
        try JSONDecoder().decode(PlanVersion.self, from: payload)
    }
}

@MainActor
final class TrainingStore {
    let container: ModelContainer
    let context: ModelContext
    let updateRestNotification: (Date?) -> Void

    init(
        inMemory: Bool = false,
        url: URL? = nil,
        updateRestNotification: @escaping (Date?) -> Void = { _ in }
    ) throws {
        self.updateRestNotification = updateRestNotification
        let schema = Schema([
            StoredPlanVersion.self, StoredPlanDraft.self, StoredTrainingSession.self, StoredLoadConvention.self, StoredDeloadWeek.self
        ])
        let configuration: ModelConfiguration
        if let url {
            configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        }
        container = try ModelContainer(for: schema, configurations: [configuration])
        context = container.mainContext
        context.autosaveEnabled = false
    }

    func activePlan(on date: Date, calendar: Calendar = LocalDate.calendar) throws -> PlanVersion {
        let versions = try planVersions()
        let localDate = LocalDate(date, calendar: calendar)
        if let plan = versions.last(where: { $0.activation <= localDate }) ?? versions.first {
            return plan
        }
        let plan = InitialPlan.make(activation: LocalDate(date, calendar: calendar))
        try context.transaction {
            context.insert(try StoredPlanVersion(plan))
        }
        return plan
    }

    func planVersions() throws -> [PlanVersion] {
        try context.fetch(FetchDescriptor<StoredPlanVersion>()).map { try $0.version() }
            .sorted { ($0.sequence ?? 0) < ($1.sequence ?? 0) }
    }

    func today(on date: Date, calendar: Calendar = LocalDate.calendar) throws -> PlanDay? {
        let plan = try activePlan(on: date, calendar: calendar)
        return try todayTraining(in: plan, on: date, calendar: calendar)?.day
    }
}
