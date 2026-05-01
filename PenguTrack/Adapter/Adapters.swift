import Foundation
import AppsFlyerLib
import FirebaseCore
import FirebaseMessaging
import WebKit
import UIKit
import UserNotifications

struct IgluKey {
    static let metrics = "pgt_metrics"
    static let waypoints = "pgt_waypoints"
    static let address = "pgt_addr"
    static let regime = "pgt_regime"
    static let voyaged = "pgt_voyaged"
    static let yes = "pgt_yes"
    static let no = "pgt_no"
    static let when = "pgt_when"
    static let pushURL = "temp_url"
    static let fcm = "fcm_token"
    static let push = "push_token"
}

final class SupabaseGatekeeperAdapter: GatekeeperPort {
    
    func attest() async throws {
        
    }
}

final class NotificationConsentAdapter: ConsentPort {
    
    func solicit() -> ConsentPromise {
        let promise = ConsentPromise()
        
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { granted, error in
            DispatchQueue.main.async {
                if error != nil {
                    promise.resolve(.faulted)
                } else if granted {
                    promise.resolve(.approved)
                } else {
                    promise.resolve(.denied)
                }
            }
        }
        
        return promise
    }
    
    func register() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
}
