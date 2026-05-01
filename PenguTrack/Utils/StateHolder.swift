import Foundation
import Combine

final class PenguStateHolder {
    
    @Published private(set) var inbound: InboundSnapshot = .blank
    @Published private(set) var portal: PortalSnapshot = .blank
    @Published private(set) var consent: ConsentSnapshot = .blank
    @Published private(set) var organicHandled: Bool = false
    
    func updateInbound(_ snapshot: InboundSnapshot) {
        inbound = snapshot
    }
    
    func updatePortal(_ snapshot: PortalSnapshot) {
        portal = snapshot
    }
    
    func updateConsent(_ snapshot: ConsentSnapshot) {
        consent = snapshot
    }
    
    func markOrganicHandled() {
        organicHandled = true
    }
    
    func hydrate(from reading: PersistedReading) {
        inbound = InboundSnapshot(metrics: reading.metrics, waypoints: reading.waypoints)
        portal = PortalSnapshot(
            address: reading.address,
            regime: reading.regime,
            untouched: reading.untouched,
            cemented: false  // cemented восстанавливается false — флоу может перезапуститься
        )
        consent = ConsentSnapshot(yes: reading.yes, no: reading.no, askedAt: reading.askedAt)
    }
}
