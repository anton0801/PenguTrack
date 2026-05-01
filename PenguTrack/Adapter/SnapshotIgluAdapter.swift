import Foundation

final class SnapshotIgluAdapter: IgluPort {
    
    private let tundraStore: UserDefaults
    private let homeStore: UserDefaults
    
    init() {
        self.tundraStore = UserDefaults(suiteName: PenguConstants.suiteTundra)!
        self.homeStore = UserDefaults.standard
    }
    
    func storeMetrics(_ data: [String: String]) {
        guard let encoded = encode(data) else { return }
        tundraStore.set(encoded, forKey: IgluKey.metrics)
    }
    
    func storeWaypoints(_ data: [String: String]) {
        guard let encoded = encode(data) else { return }
        let veiled = veil(encoded)
        tundraStore.set(veiled, forKey: IgluKey.waypoints)
    }
    
    func storeAddress(_ url: String, regime: String) {
        tundraStore.set(url, forKey: IgluKey.address)
        homeStore.set(url, forKey: IgluKey.address)
        tundraStore.set(regime, forKey: IgluKey.regime)
    }
    
    func storeConsent(_ snapshot: ConsentSnapshot) {
        tundraStore.set(snapshot.yes, forKey: IgluKey.yes)
        tundraStore.set(snapshot.no, forKey: IgluKey.no)
        if let when = snapshot.askedAt {
            let ms = when.timeIntervalSince1970 * 1000
            tundraStore.set(ms, forKey: IgluKey.when)
        }
    }
    
    func markVoyaged() {
        tundraStore.set(true, forKey: IgluKey.voyaged)
    }
    
    func recall() -> PersistedReading {
        let metricsRaw = tundraStore.string(forKey: IgluKey.metrics) ?? ""
        let metrics = decode(metricsRaw) ?? [:]
        
        let waypointsVeiled = tundraStore.string(forKey: IgluKey.waypoints) ?? ""
        let waypointsRaw = unveil(waypointsVeiled) ?? ""
        let waypoints = decode(waypointsRaw) ?? [:]
        
        let address = tundraStore.string(forKey: IgluKey.address)
        let regime = tundraStore.string(forKey: IgluKey.regime)
        let voyaged = tundraStore.bool(forKey: IgluKey.voyaged)
        
        let yes = tundraStore.bool(forKey: IgluKey.yes)
        let no = tundraStore.bool(forKey: IgluKey.no)
        let whenMs = tundraStore.double(forKey: IgluKey.when)
        let askedAt = whenMs > 0 ? Date(timeIntervalSince1970: whenMs / 1000) : nil
        
        return PersistedReading(
            metrics: metrics,
            waypoints: waypoints,
            address: address,
            regime: regime,
            untouched: !voyaged,
            yes: yes,
            no: no,
            askedAt: askedAt
        )
    }
    
    // Encode/Decode
    
    private func encode(_ dict: [String: String]) -> String? {
        let anyDict = dict.mapValues { $0 as Any }
        guard let data = try? JSONSerialization.data(withJSONObject: anyDict),
              let text = String(data: data, encoding: .utf8) else {
            return nil
        }
        return text
    }
    
    private func decode(_ text: String) -> [String: String]? {
        guard let data = text.data(using: .utf8),
              let any = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return any.mapValues { "\($0)" }
    }
    
    private func veil(_ input: String) -> String {
        let b64 = Data(input.utf8).base64EncodedString()
        return b64
            .replacingOccurrences(of: "=", with: "$")
            .replacingOccurrences(of: "+", with: ":")
    }
    
    private func unveil(_ input: String) -> String? {
        let b64 = input
            .replacingOccurrences(of: "$", with: "=")
            .replacingOccurrences(of: ":", with: "+")
        guard let data = Data(base64Encoded: b64),
              let text = String(data: data, encoding: .utf8) else {
            return nil
        }
        return text
    }
}
