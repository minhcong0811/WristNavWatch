import Foundation
import Combine
import HealthKit

/// Opt-in HealthKit reader for Live Mode (off by default to conserve Apple Watch SE battery).
@MainActor
final class HealthMetricsManager: ObservableObject {
    @Published var heartRateBPM: Double?
    @Published var stepsToday: Int?
    @Published var activeCalories: Double?

    private let store = HKHealthStore()
    private var isAuthorized = false
    private var refreshTask: Task<Void, Never>?

    func startIfEnabled(_ enabled: Bool) {
        guard enabled, HKHealthStore.isHealthDataAvailable() else {
            stop()
            return
        }
        Task {
            await requestAuthorizationIfNeeded()
            startPolling()
        }
    }

    func stop() {
        refreshTask?.cancel()
        refreshTask = nil
    }

    private func requestAuthorizationIfNeeded() async {
        guard !isAuthorized else { return }
        var readTypes = Set<HKObjectType>()
        if let hr = HKObjectType.quantityType(forIdentifier: .heartRate) { readTypes.insert(hr) }
        if let steps = HKObjectType.quantityType(forIdentifier: .stepCount) { readTypes.insert(steps) }
        if let kcal = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) { readTypes.insert(kcal) }

        do {
            try await store.requestAuthorization(toShare: [], read: readTypes)
            isAuthorized = true
        } catch {
            isAuthorized = false
        }
    }

    private func startPolling() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            while let self = self, !Task.isCancelled {
                await self.fetchLatestMetrics()
                try? await Task.sleep(nanoseconds: 15_000_000_000)
            }
        }
    }

    private func fetchLatestMetrics() async {
        guard isAuthorized else { return }
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let now = Date()

        // Heart Rate (latest sample)
        if let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) {
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let sample = await withCheckedContinuation { (continuation: CheckedContinuation<HKQuantitySample?, Never>) in
                let query = HKSampleQuery(sampleType: hrType, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, results, _ in
                    continuation.resume(returning: results?.first as? HKQuantitySample)
                }
                self.store.execute(query)
            }
            if let bpm = sample?.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute())) {
                heartRateBPM = bpm
            }
        }

        // Steps today
        if let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) {
            let pred = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)
            let total = await withCheckedContinuation { (continuation: CheckedContinuation<Double?, Never>) in
                let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: pred, options: .cumulativeSum) { _, stats, _ in
                    continuation.resume(returning: stats?.sumQuantity()?.doubleValue(for: .count()))
                }
                self.store.execute(query)
            }
            if let steps = total {
                stepsToday = Int(steps.rounded())
            }
        }

        // Active Energy today (kcal)
        if let energyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) {
            let pred = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)
            let total = await withCheckedContinuation { (continuation: CheckedContinuation<Double?, Never>) in
                let query = HKStatisticsQuery(quantityType: energyType, quantitySamplePredicate: pred, options: .cumulativeSum) { _, stats, _ in
                    continuation.resume(returning: stats?.sumQuantity()?.doubleValue(for: .kilocalorie()))
                }
                self.store.execute(query)
            }
            if let kcal = total {
                activeCalories = kcal
            }
        }
    }
}
