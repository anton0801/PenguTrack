import Foundation

struct InboundSnapshot {
    let metrics: [String: String]
    let waypoints: [String: String]
    
    static let blank = InboundSnapshot(metrics: [:], waypoints: [:])
    
    var present: Bool { !metrics.isEmpty }
    var organic: Bool { metrics["af_status"] == "Organic" }
    
    func mutating(metrics: [String: String]? = nil, waypoints: [String: String]? = nil) -> InboundSnapshot {
        InboundSnapshot(
            metrics: metrics ?? self.metrics,
            waypoints: waypoints ?? self.waypoints
        )
    }
}

struct PenguConstants {
    static let appCode = "6764069065"
    static let trackKey = "Ly2apVxNe2YsjDE5YwB5FN"
    static let suiteTundra = "group.pengutrack.tundra"
    static let cookieIglu = "pengutrack_iglu"
    static let backendShelf = "https://pengutrack.com/config.php"
    static let logIcon = "🐧 [PenguTrack]"
}

struct PortalSnapshot {
    let address: String?
    let regime: String?
    let untouched: Bool
    let cemented: Bool
    
    static let blank = PortalSnapshot(address: nil, regime: nil, untouched: true, cemented: false)
    
    func mutating(address: String? = nil, regime: String? = nil, untouched: Bool? = nil, cemented: Bool? = nil) -> PortalSnapshot {
        PortalSnapshot(
            address: address ?? self.address,
            regime: regime ?? self.regime,
            untouched: untouched ?? self.untouched,
            cemented: cemented ?? self.cemented
        )
    }
}

struct ConsentSnapshot {
    let yes: Bool
    let no: Bool
    let askedAt: Date?
    
    static let blank = ConsentSnapshot(yes: false, no: false, askedAt: nil)
    
    func ripeForAsking() -> Bool {
        guard !yes && !no else { return false }
        if let date = askedAt {
            let elapsed = Date().timeIntervalSince(date) / 86400
            return elapsed >= 3
        }
        return true
    }
    
    func mutating(yes: Bool? = nil, no: Bool? = nil, askedAt: Date? = nil) -> ConsentSnapshot {
        ConsentSnapshot(
            yes: yes ?? self.yes,
            no: no ?? self.no,
            askedAt: askedAt ?? self.askedAt
        )
    }
}

struct PersistedReading {
    let metrics: [String: String]
    let waypoints: [String: String]
    let address: String?
    let regime: String?
    let untouched: Bool
    let yes: Bool
    let no: Bool
    let askedAt: Date?
}

enum UseCaseOutcome {
    case continueWaiting
    case showApprovalPrompt
    case proceedToWeb
    case proceedToMain
}

enum PenguError: Error {
    case noInboundData
    case verificationDenied
    case portalRefused
    case malformedReply
    case linkSevered
    case quotaTopped
    case windowExpired
}
