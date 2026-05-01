import Foundation

protocol IgluPort {
    func storeMetrics(_ data: [String: String])
    func storeWaypoints(_ data: [String: String])
    func storeAddress(_ url: String, regime: String)
    func storeConsent(_ snapshot: ConsentSnapshot)
    func markVoyaged()
    func recall() -> PersistedReading
}

protocol GatekeeperPort {
    func attest() async throws
}

protocol AcquirerPort {
    func reacquire(deviceID: String) async throws -> [String: Any]
}

protocol PortalPort {
    func unveil(seed: [String: Any]) async throws -> String
}

protocol ConsentPort {
    func solicit() -> ConsentPromise
    func register()
}

final class ConsentPromise {
    
    enum Resolution {
        case approved
        case denied
        case faulted
    }
    
    private var resolutionHandler: ((Resolution) -> Void)?
    private var stored: Resolution?
    private let lock = NSLock()
    
    func onResolved(_ handler: @escaping (Resolution) -> Void) {
        lock.lock()
        if let resolution = stored {
            lock.unlock()
            handler(resolution)
        } else {
            resolutionHandler = handler
            lock.unlock()
        }
    }
    
    func resolve(_ resolution: Resolution) {
        lock.lock()
        stored = resolution
        let handler = resolutionHandler
        resolutionHandler = nil
        lock.unlock()
        
        handler?(resolution)
    }
}
