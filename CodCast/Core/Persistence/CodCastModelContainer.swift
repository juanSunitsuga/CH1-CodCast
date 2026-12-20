import Foundation
import SwiftData

enum CodCastModelContainer {
    static let schema = Schema([AudioItem.self, Mark.self])

    /// The on-disk container the app runs on.
    static func live() -> ModelContainer {
        do {
            return try ModelContainer(
                for: schema,
                configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            )
        } catch {
            // Marks live in this store. Failing loudly beats starting with an empty one
            // and letting the user believe their marks were never there.
            fatalError("Could not create the CodCast model container: \(error)")
        }
    }

    /// An in-memory container, for previews and tests.
    static func inMemory() throws -> ModelContainer {
        try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        )
    }
}
