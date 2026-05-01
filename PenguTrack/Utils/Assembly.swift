import Foundation

final class PenguAssembly {
    
    let iglu: IgluPort
    let gatekeeper: GatekeeperPort
    let acquirer: AcquirerPort
    let portal: PortalPort
    let consent: ConsentPort
    
    let holder: PenguStateHolder
    
    let hydrate: HydrateUseCase
    let ingestMetrics: IngestMetricsUseCase
    let ingestWaypoints: IngestWaypointsUseCase
    let acquisition: AcquisitionUseCase
    let grantConsent: GrantConsentUseCase
    let deferConsent: DeferConsentUseCase
    
    init() {
        let holder = PenguStateHolder()
        self.holder = holder
        
        let iglu = SnapshotIgluAdapter()
        let gatekeeper = SupabaseGatekeeperAdapter()
        let acquirer = AppsFlyerAcquirerAdapter()
        let portal = HTTPPortalAdapter()
        let consent = NotificationConsentAdapter()
        
        self.iglu = iglu
        self.gatekeeper = gatekeeper
        self.acquirer = acquirer
        self.portal = portal
        self.consent = consent
        
        self.hydrate = HydrateUseCase(iglu: iglu, holder: holder)
        self.ingestMetrics = IngestMetricsUseCase(iglu: iglu, holder: holder)
        self.ingestWaypoints = IngestWaypointsUseCase(iglu: iglu, holder: holder)
        
        let organicUseCase = OrganicReacquireUseCase(iglu: iglu, acquirer: acquirer, holder: holder)
        self.acquisition = AcquisitionUseCase(
            iglu: iglu,
            gatekeeper: gatekeeper,
            portal: portal,
            holder: holder,
            organicUseCase: organicUseCase
        )
        
        self.grantConsent = GrantConsentUseCase(iglu: iglu, consent: consent, holder: holder)
        self.deferConsent = DeferConsentUseCase(iglu: iglu, holder: holder)
    }
}
