import Foundation
import Observation
#if canImport(LocalAuthentication)
import LocalAuthentication
#endif

public enum DaywellAppLockError: Error, Equatable, Sendable {
    case authenticationFailed
    case biometricsUnavailable
}

public protocol BiometricAuthenticatorProtocol: Sendable {
    func canAuthenticate() -> Bool
    func authenticate(reason: String) async throws -> Bool
}

#if canImport(LocalAuthentication)
public final class LocalAuthenticationClient: BiometricAuthenticatorProtocol, @unchecked Sendable {
    public init() {}

    public func canAuthenticate() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)
    }

    public func authenticate(reason: String) async throws -> Bool {
        let context = LAContext()
        return try await withCheckedThrowingContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, error in
                if success {
                    continuation.resume(returning: true)
                } else {
                    continuation.resume(throwing: DaywellAppLockError.authenticationFailed)
                }
            }
        }
    }
}
#endif

@MainActor
@Observable
public final class AppLockManager {
    public let timeout: TimeInterval
    private let authenticator: any BiometricAuthenticatorProtocol

    public var isAppLockEnabled: Bool = false {
        didSet {
            if !isAppLockEnabled {
                isLocked = false
                lastBackgroundTimestamp = nil
            }
        }
    }
    public var isLocked: Bool = false
    private var lastBackgroundTimestamp: Date?

    #if canImport(LocalAuthentication)
    public init(
        authenticator: any BiometricAuthenticatorProtocol = LocalAuthenticationClient(),
        timeout: TimeInterval = 60
    ) {
        self.authenticator = authenticator
        self.timeout = timeout
    }
    #else
    public init(
        authenticator: any BiometricAuthenticatorProtocol,
        timeout: TimeInterval = 60
    ) {
        self.authenticator = authenticator
        self.timeout = timeout
    }
    #endif

    public func lockOnLaunchIfNeeded() {
        if isAppLockEnabled {
            isLocked = true
        }
    }

    public func sceneDidEnterBackground(at timestamp: Date = Date()) {
        guard isAppLockEnabled else { return }
        lastBackgroundTimestamp = timestamp
    }

    public func sceneWillEnterForeground(at timestamp: Date = Date()) -> Bool {
        guard isAppLockEnabled else {
            isLocked = false
            return false
        }

        guard let bgTime = lastBackgroundTimestamp else {
            return isLocked
        }

        let elapsed = timestamp.timeIntervalSince(bgTime)
        if elapsed >= timeout {
            isLocked = true
            return true
        }

        return isLocked
    }

    @discardableResult
    public func authenticate(reason: String = "Unlock Daywell") async throws -> Bool {
        let success = try await authenticator.authenticate(reason: reason)
        if success {
            isLocked = false
            lastBackgroundTimestamp = nil
            return true
        } else {
            throw DaywellAppLockError.authenticationFailed
        }
    }
}
