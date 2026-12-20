import Foundation
import SwiftData

/// The only code path that creates or deletes marks.
/// Views call this; they never insert or delete `Mark` models directly.
@MainActor
final class MarkService {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Saves a mark at `position` on `item`.
    ///
    /// The position is clamped into the item's duration when one is known. A
    /// negative or NaN position becomes 0 rather than being rejected — losing the
    /// mark would be worse than saving a slightly-off one.
    @discardableResult
    func addMark(
        to item: AudioItem,
        at position: TimeInterval,
        origin: MarkOrigin,
        createdAt: Date = .now
    ) -> Mark {
        let mark = Mark(
            position: clamp(position, duration: item.duration),
            createdAt: createdAt,
            origin: origin,
            item: item
        )
        context.insert(mark)
        item.marks.append(mark)
        save()
        return mark
    }

    /// Deletes one mark.
    func delete(_ mark: Mark) {
        if let item = mark.item {
            item.marks.removeAll { $0.id == mark.id }
        }
        context.delete(mark)
        save()
    }

    /// Deletes every mark on one item. Callers must confirm with the user first.
    func deleteAll(from item: AudioItem) {
        let doomed = item.marks
        item.marks.removeAll()
        for mark in doomed {
            context.delete(mark)
        }
        save()
    }

    /// Marks on one item, sorted by position, ascending.
    func marks(for item: AudioItem) -> [Mark] {
        item.sortedMarks
    }

    /// Every item carrying at least one mark, most recently played first.
    /// Backs Library → Marked Episodes.
    func markedItems() -> [AudioItem] {
        let descriptor = FetchDescriptor<AudioItem>(
            sortBy: [SortDescriptor(\.lastPlayedAt, order: .reverse)]
        )
        let items = (try? context.fetch(descriptor)) ?? []
        return items.filter { !$0.marks.isEmpty }
    }

    private func clamp(_ position: TimeInterval, duration: TimeInterval?) -> TimeInterval {
        guard position.isFinite else { return 0 }
        let lowerBounded = max(position, 0)
        guard let duration, duration > 0 else { return lowerBounded }
        return min(lowerBounded, duration)
    }

    private func save() {
        do {
            try context.save()
        } catch {
            assertionFailure("Failed to save marks: \(error)")
        }
    }
}
