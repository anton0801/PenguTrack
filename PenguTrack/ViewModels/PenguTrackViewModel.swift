import Foundation
import Combine

@MainActor
final class PenguTrackViewModel: ObservableObject {
    
    @Published var navigateToMain = false {
        didSet {
            if navigateToMain {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var navigateToWeb = false {
        didSet {
            if navigateToWeb {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var showPermissionPrompt = false
    @Published var showOfflineView = false
    
    private let assembly: PenguAssembly
    private var deadlineTask: Task<Void, Never>?
    
    private var uiLocked: Bool = false
    
    init() {
        self.assembly = PenguAssembly()
    }
    
    deinit {
        deadlineTask?.cancel()
    }
    
    func boot() {
        Task {
            assembly.hydrate.execute()
            armDeadline()
        }
    }
    
    func ingestAttribution(_ data: [String: Any]) {
        Task {
            assembly.ingestMetrics.execute(data)
            
            let outcome = await assembly.acquisition.execute()
            applyOutcome(outcome)
        }
    }
    
    func ingestDeeplinks(_ data: [String: Any]) {
        Task {
            assembly.ingestWaypoints.execute(data)
        }
    }
    
    func grantConsent() {
        Task {
            let outcome = await assembly.grantConsent.execute()
            showPermissionPrompt = false
            applyOutcome(outcome)
        }
    }
    
    func skipConsent() {
        let outcome = assembly.deferConsent.execute()
        showPermissionPrompt = false
        applyOutcome(outcome)
    }
    
    func networkConnectivityChanged(_ connected: Bool) {
        showOfflineView = !connected
    }
    
    private func applyOutcome(_ outcome: UseCaseOutcome) {
        guard !uiLocked else {
            return
        }
        
        switch outcome {
        case .continueWaiting:
            break
        case .showApprovalPrompt:
            showPermissionPrompt = true
        case .proceedToWeb:
            navigateToWeb = true
        case .proceedToMain:
            navigateToMain = true
        }
    }
    
    private func armDeadline() {
        deadlineTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            
            guard let self = self else { return }
            
            let shouldFire = self.assembly.acquisition.reportTimeoutFired()
            if shouldFire {
                self.applyOutcome(.proceedToMain)
            }
        }
    }
}
