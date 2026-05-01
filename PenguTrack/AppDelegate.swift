import UIKit
import FirebaseCore
import FirebaseMessaging
import AppTrackingTransparency
import UserNotifications
import AppsFlyerLib

final class AppDelegate: UIResponder, UIApplicationDelegate {
    
    private var launchChain: LaunchHandler?
    
    private let inboundCollector = InboundCollector()
    private let pushDispatcher = PushDispatcher()
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        
        // Wire up callbacks
        inboundCollector.metricsRelay = { [weak self] data in
            self?.relayMetrics(data)
        }
        inboundCollector.waypointsRelay = { [weak self] data in
            self?.relayWaypoints(data)
        }
        
        // Build chain: Firebase → Messaging → AppsFlyer
        launchChain = FirebaseLaunchHandler()
            .chain(MessagingLaunchHandler(
                messagingDelegate: self,
                notificationDelegate: self
            ))
            .chain(AppsFlyerLaunchHandler(
                delegate: self,
                deeplinkDelegate: self
            ))
        
        launchChain?.handle()
        
        if let remote = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
            pushDispatcher.dispatch(remote)
        }
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onActivation),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        
        return true
    }
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Messaging.messaging().apnsToken = deviceToken
    }
    
    @objc private func onActivation() {
        AppsFlyerLaunchHandler.startTracking()
    }
    
    private func relayMetrics(_ data: [AnyHashable: Any]) {
        NotificationCenter.default.post(
            name: .init("ConversionDataReceived"),
            object: nil,
            userInfo: ["conversionData": data]
        )
    }
    
    private func relayWaypoints(_ data: [AnyHashable: Any]) {
        NotificationCenter.default.post(
            name: .init("deeplink_values"),
            object: nil,
            userInfo: ["deeplinksData": data]
        )
    }
}

extension AppDelegate: MessagingDelegate {
    func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        messaging.token { token, err in
            guard err == nil, let t = token else { return }
            
            UserDefaults.standard.set(t, forKey: IgluKey.fcm)
            UserDefaults.standard.set(t, forKey: IgluKey.push)
            UserDefaults(suiteName: PenguConstants.suiteTundra)?.set(t, forKey: "shared_fcm")
        }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        pushDispatcher.dispatch(notification.request.content.userInfo)
        completionHandler([.banner, .sound, .badge])
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        pushDispatcher.dispatch(response.notification.request.content.userInfo)
        completionHandler()
    }
    
    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        pushDispatcher.dispatch(userInfo)
        completionHandler(.newData)
    }
}

extension AppDelegate: AppsFlyerLibDelegate, DeepLinkDelegate {
    func onConversionDataSuccess(_ data: [AnyHashable: Any]) {
        inboundCollector.captureMetrics(data)
    }
    
    func onConversionDataFail(_ error: Error) {
        inboundCollector.captureMetrics([
            "error": true,
            "error_desc": error.localizedDescription
        ])
    }
    
    func didResolveDeepLink(_ result: DeepLinkResult) {
        guard case .found = result.status,
              let link = result.deepLink else { return }
        
        inboundCollector.captureWaypoints(link.clickEvent)
    }
}

protocol LaunchHandler: AnyObject {
    var next: LaunchHandler? { get set }
    func handle()
}

extension LaunchHandler {
    @discardableResult
    func chain(_ handler: LaunchHandler) -> LaunchHandler {
        self.next = handler
        return handler
    }
}

final class FirebaseLaunchHandler: LaunchHandler {
    var next: LaunchHandler?
    
    func handle() {
        FirebaseApp.configure()
        next?.handle()
    }
}

// MARK: - Handler #2: Messaging

final class MessagingLaunchHandler: LaunchHandler {
    var next: LaunchHandler?
    
    private weak var messagingDelegate: MessagingDelegate?
    private weak var notificationDelegate: UNUserNotificationCenterDelegate?
    
    init(messagingDelegate: MessagingDelegate, notificationDelegate: UNUserNotificationCenterDelegate) {
        self.messagingDelegate = messagingDelegate
        self.notificationDelegate = notificationDelegate
    }
    
    func handle() {
        Messaging.messaging().delegate = messagingDelegate
        UNUserNotificationCenter.current().delegate = notificationDelegate
        UIApplication.shared.registerForRemoteNotifications()
        next?.handle()
    }
}

// MARK: - Handler #3: AppsFlyer

final class AppsFlyerLaunchHandler: LaunchHandler {
    var next: LaunchHandler?
    
    private weak var delegate: AppsFlyerLibDelegate?
    private weak var deeplinkDelegate: DeepLinkDelegate?
    
    init(delegate: AppsFlyerLibDelegate, deeplinkDelegate: DeepLinkDelegate) {
        self.delegate = delegate
        self.deeplinkDelegate = deeplinkDelegate
    }
    
    func handle() {
        let sdk = AppsFlyerLib.shared()
        sdk.appsFlyerDevKey = PenguConstants.trackKey
        sdk.appleAppID = PenguConstants.appCode
        sdk.delegate = delegate
        sdk.deepLinkDelegate = deeplinkDelegate
        sdk.isDebug = false
        
        next?.handle()
    }
    
    static func startTracking() {
        if #available(iOS 14, *) {
            AppsFlyerLib.shared().waitForATTUserAuthorization(timeoutInterval: 60)
            
            ATTrackingManager.requestTrackingAuthorization { status in
                DispatchQueue.main.async {
                    AppsFlyerLib.shared().start()
                    UserDefaults.standard.set(status.rawValue, forKey: "att_status")
                }
            }
        } else {
            AppsFlyerLib.shared().start()
        }
    }
}

// MARK: - Inbound Collector (буферизация attribution + waypoints)

final class InboundCollector: NSObject {
    
    var metricsRelay: (([AnyHashable: Any]) -> Void)?
    var waypointsRelay: (([AnyHashable: Any]) -> Void)?
    
    private var metricsBuffer: [AnyHashable: Any] = [:]
    private var waypointsBuffer: [AnyHashable: Any] = [:]
    private var fuseTimer: Timer?
    
    func captureMetrics(_ data: [AnyHashable: Any]) {
        metricsBuffer = data
        scheduleFuse()
        
        if !waypointsBuffer.isEmpty {
            performFuse()
        }
    }
    
    func captureWaypoints(_ data: [AnyHashable: Any]) {
        guard !UserDefaults.standard.bool(forKey: IgluKey.voyaged) else { return }
        
        waypointsBuffer = data
        waypointsRelay?(data)
        fuseTimer?.invalidate()
        
        if !metricsBuffer.isEmpty {
            performFuse()
        }
    }
    
    private func scheduleFuse() {
        fuseTimer?.invalidate()
        fuseTimer = Timer.scheduledTimer(
            withTimeInterval: 2.5,
            repeats: false
        ) { [weak self] _ in
            self?.performFuse()
        }
    }
    
    private func performFuse() {
        var combined = metricsBuffer
        
        for (k, v) in waypointsBuffer {
            let prefixed = "deep_\(k)"
            if combined[prefixed] == nil {
                combined[prefixed] = v
            }
        }
        
        metricsRelay?(combined)
    }
}

// MARK: - Push Dispatcher

final class PushDispatcher: NSObject {
    
    func dispatch(_ payload: [AnyHashable: Any]) {
        guard let url = excavate(payload) else { return }
        
        UserDefaults.standard.set(url, forKey: IgluKey.pushURL)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            NotificationCenter.default.post(
                name: .init("LoadTempURL"),
                object: nil,
                userInfo: ["temp_url": url]
            )
        }
    }
    
    private func excavate(_ payload: [AnyHashable: Any]) -> String? {
        if let direct = payload["url"] as? String {
            return direct
        }
        if let nested = payload["data"] as? [String: Any],
           let url = nested["url"] as? String {
            return url
        }
        if let aps = payload["aps"] as? [String: Any],
           let nested = aps["data"] as? [String: Any],
           let url = nested["url"] as? String {
            return url
        }
        if let custom = payload["custom"] as? [String: Any],
           let url = custom["target_url"] as? String {
            return url
        }
        return nil
    }
}
