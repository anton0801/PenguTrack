import Foundation
import AppsFlyerLib

final class HydrateUseCase {
    
    private let iglu: IgluPort
    private let holder: PenguStateHolder
    
    init(iglu: IgluPort, holder: PenguStateHolder) {
        self.iglu = iglu
        self.holder = holder
    }
    
    func execute() {
        let reading = iglu.recall()
        holder.hydrate(from: reading)
    }
}

final class IngestMetricsUseCase {
    
    private let iglu: IgluPort
    private let holder: PenguStateHolder
    
    init(iglu: IgluPort, holder: PenguStateHolder) {
        self.iglu = iglu
        self.holder = holder
    }
    
    func execute(_ raw: [String: Any]) {
        let mapped = raw.mapValues { "\($0)" }
        holder.updateInbound(holder.inbound.mutating(metrics: mapped))
        iglu.storeMetrics(mapped)
    }
}

final class IngestWaypointsUseCase {
    
    private let iglu: IgluPort
    private let holder: PenguStateHolder
    
    init(iglu: IgluPort, holder: PenguStateHolder) {
        self.iglu = iglu
        self.holder = holder
    }
    
    func execute(_ raw: [String: Any]) {
        let mapped = raw.mapValues { "\($0)" }
        holder.updateInbound(holder.inbound.mutating(waypoints: mapped))
        iglu.storeWaypoints(mapped)
    }
}

final class OrganicReacquireUseCase {
    
    private let iglu: IgluPort
    private let acquirer: AcquirerPort
    private let holder: PenguStateHolder
    
    init(iglu: IgluPort, acquirer: AcquirerPort, holder: PenguStateHolder) {
        self.iglu = iglu
        self.acquirer = acquirer
        self.holder = holder
    }
    
    func execute() async {
        try? await Task.sleep(nanoseconds: 5_000_000_000)
        
        guard !holder.portal.cemented else { return }
        
        let deviceID = AppsFlyerLib.shared().getAppsFlyerUID()
        
        do {
            var fetched = try await acquirer.reacquire(deviceID: deviceID)
            
            for (k, v) in holder.inbound.waypoints {
                if fetched[k] == nil {
                    fetched[k] = v
                }
            }
            
            let mapped = fetched.mapValues { "\($0)" }
            holder.updateInbound(holder.inbound.mutating(metrics: mapped))
            iglu.storeMetrics(mapped)
        } catch {
        }
    }
}

final class AcquisitionUseCase {
    
    private let iglu: IgluPort
    private let gatekeeper: GatekeeperPort
    private let portal: PortalPort
    private let holder: PenguStateHolder
    private let organicUseCase: OrganicReacquireUseCase
    
    private var sequenceCompleted: Bool = false
    
    init(
        iglu: IgluPort,
        gatekeeper: GatekeeperPort,
        portal: PortalPort,
        holder: PenguStateHolder,
        organicUseCase: OrganicReacquireUseCase
    ) {
        self.iglu = iglu
        self.gatekeeper = gatekeeper
        self.portal = portal
        self.holder = holder
        self.organicUseCase = organicUseCase
    }
    
    func execute() async -> UseCaseOutcome {
        guard !sequenceCompleted else { return .continueWaiting }
        
        if let tempURL = UserDefaults.standard.string(forKey: IgluKey.pushURL),
           !tempURL.isEmpty {
            return finalize(url: tempURL)
        }
        
        guard holder.inbound.present else {
            return .continueWaiting
        }
        
        do {
            try await gatekeeper.attest()
        } catch {
            sequenceCompleted = true
            return .proceedToMain
        }
        
        if holder.inbound.organic && holder.portal.untouched && !holder.organicHandled {
            holder.markOrganicHandled()
            await organicUseCase.execute()
        }
        
        do {
            let url = try await portal.unveil(seed: holder.inbound.metrics.mapValues { $0 as Any })
            return finalize(url: url)
        } catch {
            sequenceCompleted = true
            return .proceedToMain
        }
    }
    
    func reportTimeoutFired() -> Bool {
        guard !sequenceCompleted else {
            return false
        }
        sequenceCompleted = true
        return true
    }
    
    private func finalize(url: String) -> UseCaseOutcome {
        let needsConsent = holder.consent.ripeForAsking()
        
        let updatedPortal = holder.portal.mutating(
            address: url,
            regime: "Active",
            untouched: false,
            cemented: true
        )
        holder.updatePortal(updatedPortal)
        
        iglu.storeAddress(url, regime: "Active")
        iglu.markVoyaged()
        
        UserDefaults.standard.removeObject(forKey: IgluKey.pushURL)
        
        sequenceCompleted = true
        
        return needsConsent ? .showApprovalPrompt : .proceedToWeb
    }
}

final class GrantConsentUseCase {
    
    private let iglu: IgluPort
    private let consent: ConsentPort
    private let holder: PenguStateHolder
    
    init(iglu: IgluPort, consent: ConsentPort, holder: PenguStateHolder) {
        self.iglu = iglu
        self.consent = consent
        self.holder = holder
    }
    
    func execute() async -> UseCaseOutcome {
        var localConsent = holder.consent
        
        let resolution = await withCheckedContinuation { (continuation: CheckedContinuation<ConsentPromise.Resolution, Never>) in
            let promise = consent.solicit()
            promise.onResolved { resolution in
                continuation.resume(returning: resolution)
            }
        }
        
        let now = Date()
        
        switch resolution {
        case .approved:
            localConsent = localConsent.mutating(yes: true, no: false, askedAt: now)
            consent.register()
        case .denied, .faulted:
            localConsent = localConsent.mutating(yes: false, no: true, askedAt: now)
        }
        
        holder.updateConsent(localConsent)
        iglu.storeConsent(localConsent)
        
        return .proceedToWeb
    }
}

final class DeferConsentUseCase {
    
    private let iglu: IgluPort
    private let holder: PenguStateHolder
    
    init(iglu: IgluPort, holder: PenguStateHolder) {
        self.iglu = iglu
        self.holder = holder
    }
    
    func execute() -> UseCaseOutcome {
        let updated = holder.consent.mutating(askedAt: Date())
        holder.updateConsent(updated)
        iglu.storeConsent(updated)
        
        return .proceedToWeb
    }
}
