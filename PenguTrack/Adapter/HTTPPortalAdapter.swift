import FirebaseCore
import FirebaseMessaging
import WebKit
import AppsFlyerLib
import Combine

final class HTTPPortalAdapter: PortalPort {
    
    private let session: URLSession
    private let backoffs: [Double] = [48.0, 96.0, 192.0]
    
    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }
    
    private var browserAgent: String = WKWebView().value(forKey: "userAgent") as? String ?? ""
    
    func unveil(seed: [String: Any]) async throws -> String {
        guard let endpoint = URL(string: PenguConstants.backendShelf) else {
            throw PenguError.malformedReply
        }
        
        var body: [String: Any] = seed
        body["os"] = "iOS"
        body["af_id"] = AppsFlyerLib.shared().getAppsFlyerUID()
        body["bundle_id"] = Bundle.main.bundleIdentifier ?? ""
        body["firebase_project_id"] = FirebaseApp.app()?.options.gcmSenderID
        body["store_id"] = "id\(PenguConstants.appCode)"
        body["push_token"] = UserDefaults.standard.string(forKey: IgluKey.push)
            ?? Messaging.messaging().fcmToken
        body["locale"] = Locale.preferredLanguages.first?.prefix(2).uppercased() ?? "EN"
        
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(browserAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        var lastError: Error?
        
        for (idx, delay) in backoffs.enumerated() {
            do {
                return try await singleAttempt(request)
            } catch PenguError.portalRefused {
                throw PenguError.portalRefused
            } catch PenguError.quotaTopped {
                let waitTime = delay * Double(idx + 1)
                try await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
                continue
            } catch {
                lastError = error
                if idx < backoffs.count - 1 {
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
            }
        }
        
        throw lastError ?? PenguError.linkSevered
    }
    
    private func singleAttempt(_ request: URLRequest) async throws -> String {
        let (data, response) = try await session.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw PenguError.linkSevered
        }
    
        if http.statusCode == 404 {
            throw PenguError.portalRefused
        }
        
        if http.statusCode == 429 {
            throw PenguError.quotaTopped
        }
        
        guard (200...299).contains(http.statusCode) else {
            throw PenguError.linkSevered
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PenguError.malformedReply
        }
        
        guard let ok = json["ok"] as? Bool else {
            throw PenguError.malformedReply
        }
        
        if !ok {
            throw PenguError.portalRefused
        }
        
        guard let url = json["url"] as? String else {
            throw PenguError.malformedReply
        }
        
        return url
    }
}
