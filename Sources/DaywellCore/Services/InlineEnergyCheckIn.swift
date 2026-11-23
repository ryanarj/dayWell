import Foundation

/// Saves an inline energy check-in from Today (DW-EASE-001).
///
/// A tap saves straight away. VoiceOver adjustments wait for a short pause
/// after the last change, so stepping through levels is one write, not many.
@MainActor
public final class InlineEnergyCheckIn {
    public typealias Sleep = @Sendable (Duration) async throws -> Void

    public static let defaultDebounce: Duration = .milliseconds(600)

    private let debounce: Duration
    private let sleep: Sleep
    private let onCommit: @MainActor (Int) -> Void
    private var pendingTask: Task<Void, Never>?
    private var lastScheduledTask: Task<Void, Never>?
    private var generation = 0

    public init(
        debounce: Duration = InlineEnergyCheckIn.defaultDebounce,
        sleep: @escaping Sleep = { try await Task.sleep(for: $0) },
        onCommit: @escaping @MainActor (Int) -> Void
    ) {
        self.debounce = debounce
        self.sleep = sleep
        self.onCommit = onCommit
    }

    public var hasPendingCommit: Bool {
        pendingTask != nil
    }

    public func select(_ level: Int, source: EnergySelectionSource) {
        guard DaywellValidator.energyRange.contains(level) else { return }
        cancelPending()

        switch source {
        case .tap:
            onCommit(level)
        case .adjustment:
            let token = generation
            let delay = debounce
            let sleep = sleep
            let task = Task { [weak self] in
                do {
                    try await sleep(delay)
                } catch {
                    return
                }
                guard let self, !Task.isCancelled, self.generation == token else { return }
                self.pendingTask = nil
                self.onCommit(level)
            }
            pendingTask = task
            lastScheduledTask = task
        }
    }

    public func cancelPending() {
        generation += 1
        pendingTask?.cancel()
        pendingTask = nil
    }

    /// Waits for the most recently scheduled adjustment to finish (or be cancelled).
    public func waitForPendingCommit() async {
        await lastScheduledTask?.value
    }
}
