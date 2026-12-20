import Foundation
import SwiftData
import Testing

@testable import CodCast

@MainActor
struct MarkServiceTests {
    /// A fresh in-memory store with one 756-second episode in it.
    ///
    /// The container is part of the fixture on purpose: releasing it resets the
    /// context and destroys every model instance still held by the test.
    private struct Fixture {
        let container: ModelContainer
        let context: ModelContext
        let service: MarkService
        let item: AudioItem
    }

    private func makeFixture() throws -> Fixture {
        let container = try CodCastModelContainer.inMemory()
        let context = container.mainContext
        let item = AudioItem(
            key: "codcast:s1e1",
            title: "Episode 1: Welcome to Coding;",
            author: "Ivan Aldinata",
            seriesTitle: "Welcome to Coding;",
            season: 1,
            episode: 1,
            duration: 756
        )
        context.insert(item)
        return Fixture(
            container: container,
            context: context,
            service: MarkService(context: context),
            item: item
        )
    }

    @Test func addingAMarkStoresThePositionExactly() throws {
        let fixture = try makeFixture()
        let (service, item) = (fixture.service, fixture.item)

        let mark = service.addMark(to: item, at: 110.25, origin: .rideMode)

        #expect(mark.position == 110.25)
        #expect(mark.origin == .rideMode)
        #expect(item.marks.count == 1)
    }

    @Test func marksAreSortedByPositionAscending() throws {
        let fixture = try makeFixture()
        let (service, item) = (fixture.service, fixture.item)

        service.addMark(to: item, at: 391, origin: .home)
        service.addMark(to: item, at: 110, origin: .playerSheet)
        service.addMark(to: item, at: 162, origin: .rideMode)

        #expect(service.marks(for: item).map(\.position) == [110, 162, 391])
    }

    @Test func aPositionPastTheEndIsClampedToTheDuration() throws {
        let fixture = try makeFixture()
        let (service, item) = (fixture.service, fixture.item)

        let mark = service.addMark(to: item, at: 10_000, origin: .home)

        #expect(mark.position == 756)
    }

    @Test func aNegativeOrNonFinitePositionBecomesZeroRatherThanBeingDropped() throws {
        let fixture = try makeFixture()
        let (service, item) = (fixture.service, fixture.item)

        let negative = service.addMark(to: item, at: -12, origin: .home)
        let notANumber = service.addMark(to: item, at: .nan, origin: .home)

        #expect(negative.position == 0)
        #expect(notANumber.position == 0)
        #expect(item.marks.count == 2)
    }

    @Test func anItemWithNoDurationKeepsThePositionItWasGiven() throws {
        let container = try CodCastModelContainer.inMemory()
        let context = container.mainContext
        let item = AudioItem(key: "rss:feed:item", title: "Unknown length")
        context.insert(item)
        let service = MarkService(context: context)

        let mark = service.addMark(to: item, at: 4_000, origin: .remote)

        #expect(mark.position == 4_000)
    }

    @Test func deletingOneMarkLeavesTheOthersAlone() throws {
        let fixture = try makeFixture()
        let (service, item) = (fixture.service, fixture.item)
        service.addMark(to: item, at: 110, origin: .home)
        let doomed = service.addMark(to: item, at: 162, origin: .home)
        service.addMark(to: item, at: 391, origin: .home)

        service.delete(doomed)

        #expect(service.marks(for: item).map(\.position) == [110, 391])
    }

    @Test func deleteAllRemovesEveryMarkOnThatItemOnly() throws {
        let fixture = try makeFixture()
        let (service, item, context) = (fixture.service, fixture.item, fixture.context)
        let other = AudioItem(key: "codcast:s1e2", title: "Episode 2", duration: 812)
        context.insert(other)

        service.addMark(to: item, at: 110, origin: .home)
        service.addMark(to: item, at: 162, origin: .home)
        service.addMark(to: other, at: 45, origin: .home)

        service.deleteAll(from: item)

        #expect(service.marks(for: item).isEmpty)
        #expect(service.marks(for: other).count == 1)
    }

    @Test func deletingAnItemCascadesToItsMarks() throws {
        let fixture = try makeFixture()
        let (service, item, context) = (fixture.service, fixture.item, fixture.context)
        service.addMark(to: item, at: 110, origin: .home)
        service.addMark(to: item, at: 162, origin: .home)

        context.delete(item)
        try context.save()

        let remaining = try context.fetch(FetchDescriptor<Mark>())
        #expect(remaining.isEmpty)
    }

    @Test func markedItemsListsOnlyItemsCarryingMarks() throws {
        let fixture = try makeFixture()
        let (service, item, context) = (fixture.service, fixture.item, fixture.context)
        let unmarked = AudioItem(key: "codcast:s1e4", title: "Episode 4", duration: 688)
        context.insert(unmarked)
        service.addMark(to: item, at: 110, origin: .home)

        let marked = service.markedItems()

        #expect(marked.map(\.key) == ["codcast:s1e1"])
    }

    @Test func marksSurviveAReimportOfTheSameCatalog() async throws {
        let container = try CodCastModelContainer.inMemory()
        let context = container.mainContext
        let source = CodCastPodcastSource()
        let catalog = AudioCatalog(context: context)

        try await catalog.importCatalog(from: source)
        let item = try #require(catalog.item(withKey: "codcast:s1e1"))
        MarkService(context: context).addMark(to: item, at: 110, origin: .home)

        // Re-importing must update metadata in place, not orphan the marks.
        try await catalog.importCatalog(from: source)

        let reloaded = try #require(catalog.item(withKey: "codcast:s1e1"))
        #expect(reloaded.marks.count == 1)
        #expect(reloaded.marks.first?.position == 110)
    }
}
