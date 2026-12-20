import Foundation
import SwiftData
import Testing

@testable import CodCast

/// Position persistence drives "Continue Listening", so it is tested against the
/// stored model rather than against `AVPlayer`.
@MainActor
struct PlaybackPositionTests {
    /// The container is part of the fixture on purpose: releasing it resets the
    /// context and destroys every model instance still held by the test.
    private struct Fixture {
        let container: ModelContainer
        let context: ModelContext
        let engine: PlaybackEngine
        let item: AudioItem
    }

    private func makeFixture() throws -> Fixture {
        let container = try CodCastModelContainer.inMemory()
        let context = container.mainContext
        let item = AudioItem(
            key: "codcast:s1e1",
            title: "Episode 1: Welcome to Coding;",
            duration: 756
        )
        context.insert(item)

        let engine = PlaybackEngine()
        engine.start(modelContext: context)
        return Fixture(container: container, context: context, engine: engine, item: item)
    }

    @Test func loadingAnItemResumesFromItsSavedPosition() throws {
        let fixture = try makeFixture()
        let (engine, item) = (fixture.engine, fixture.item)
        item.lastPosition = 300

        engine.load(item)

        #expect(engine.currentItem?.key == item.key)
        #expect(engine.position == 300)
    }

    @Test func loadingStampsLastPlayedAt() throws {
        let fixture = try makeFixture()
        let (engine, item) = (fixture.engine, fixture.item)
        #expect(item.lastPlayedAt == nil)

        engine.load(item)

        #expect(item.lastPlayedAt != nil)
    }

    @Test func seekingPersistsTheNewPosition() throws {
        let fixture = try makeFixture()
        let (engine, item) = (fixture.engine, fixture.item)
        engine.load(item)

        engine.seek(to: 421)

        #expect(engine.position == 421)
        #expect(item.lastPosition == 421)
    }

    @Test func seekingPastTheEndClampsToTheDuration() throws {
        let fixture = try makeFixture()
        let (engine, item) = (fixture.engine, fixture.item)
        engine.load(item)

        engine.seek(to: 5_000)

        #expect(engine.position == 756)
        #expect(item.lastPosition == 756)
    }

    @Test func seekingBeforeTheStartClampsToZero() throws {
        let fixture = try makeFixture()
        let (engine, item) = (fixture.engine, fixture.item)
        engine.load(item)
        engine.seek(to: 30)

        engine.skip(by: -SkipInterval.rideMode)

        #expect(engine.position == 15)

        engine.skip(by: -SkipInterval.rideMode)
        engine.skip(by: -SkipInterval.rideMode)

        #expect(engine.position == 0)
    }

    @Test func backgroundingPersistsThePosition() throws {
        let fixture = try makeFixture()
        let (engine, item) = (fixture.engine, fixture.item)
        engine.load(item)
        engine.seek(to: 200)
        item.lastPosition = 0

        engine.applicationDidEnterBackground()

        #expect(item.lastPosition == 200)
    }

    @Test func switchingItemsSavesThePositionOfTheOneBeingLeft() throws {
        let fixture = try makeFixture()
        let (engine, first, context) = (fixture.engine, fixture.item, fixture.context)
        let second = AudioItem(key: "codcast:s1e2", title: "Episode 2", duration: 812)
        context.insert(second)

        engine.load(first)
        engine.seek(to: 250)
        engine.load(second)

        #expect(first.lastPosition == 250)
        #expect(engine.currentItem?.key == second.key)
    }

    @Test func reloadingTheCurrentItemDoesNotRestartIt() throws {
        let fixture = try makeFixture()
        let (engine, item) = (fixture.engine, fixture.item)
        engine.load(item)
        engine.seek(to: 400)

        engine.load(item)

        #expect(engine.position == 400)
    }

    @Test func markingReadsThePositionThePlayerIsAt() throws {
        let fixture = try makeFixture()
        let (engine, item, context) = (fixture.engine, fixture.item, fixture.context)
        engine.load(item)
        engine.seek(to: 162)

        let mark = MarkService(context: context)
            .addMark(to: item, at: engine.currentPosition(), origin: .rideMode)

        #expect(mark.position == 162)
    }
}
