@testable import DesignSystem
import Foundation
import Testing

@MainActor
struct DelayedSchedulerTests {
    @Test("mainQueue scheduler runs the work item after the delay")
    func mainQueueRunsWorkItem() async {
        await confirmation { ran in
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                let item = DispatchWorkItem {
                    ran()
                    continuation.resume()
                }
                DelayedSchedulers.mainQueue(delay: 0.01, workItem: item)
            }
        }
    }
    
    @Test("mainQueue scheduler does not run a cancelled work item")
    func mainQueueSkipsCancelledWorkItem() async throws {
        var didRun = false
        let item = DispatchWorkItem { didRun = true }
        DelayedSchedulers.mainQueue(delay: 0.01, workItem: item)
        item.cancel()
        try await Task.sleep(nanoseconds: 100_000_000)
        #expect(!didRun)
    }
}
