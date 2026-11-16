import Foundation
import Testing
@testable import DaywellCore

@Suite("DW-PRIV-004 App Lock and Biometric Authentication")
@MainActor
struct AppLockServiceTests {

    private final class MockBiometricAuthenticator: BiometricAuthenticatorProtocol, @unchecked Sendable {
        var canAuth: Bool = true
        var shouldSucceed: Bool = true
        var authCallCount = 0

        func canAuthenticate() -> Bool {
            canAuth
        }

        func authenticate(reason: String) async throws -> Bool {
            authCallCount += 1
            if shouldSucceed {
                return true
            } else {
                throw DaywellAppLockError.authenticationFailed
            }
        }
    }

    @Test("DW-PRIV-004 Returning to app within 1 minute does not require authentication")
    func backgroundWithinOneMinuteDoesNotRequireAuth() {
        let auth = MockBiometricAuthenticator()
        let lockManager = AppLockManager(authenticator: auth, timeout: 60)
        lockManager.isAppLockEnabled = true

        let t0 = Date(timeIntervalSince1970: 1000)
        lockManager.sceneDidEnterBackground(at: t0)

        // 30 seconds later
        let t1 = Date(timeIntervalSince1970: 1030)
        let needsAuth = lockManager.sceneWillEnterForeground(at: t1)

        #expect(needsAuth == false)
        #expect(lockManager.isLocked == false)
    }

    @Test("DW-PRIV-004 Returning after 1 minute in background locks app and requires authentication")
    func backgroundAfterOneMinuteRequiresAuth() async throws {
        let auth = MockBiometricAuthenticator()
        let lockManager = AppLockManager(authenticator: auth, timeout: 60)
        lockManager.isAppLockEnabled = true

        let t0 = Date(timeIntervalSince1970: 1000)
        lockManager.sceneDidEnterBackground(at: t0)

        // 61 seconds later
        let t1 = Date(timeIntervalSince1970: 1061)
        let needsAuth = lockManager.sceneWillEnterForeground(at: t1)

        #expect(needsAuth == true)
        #expect(lockManager.isLocked == true)

        // Authenticate succeeds
        let unlocked = try await lockManager.authenticate(reason: "Unlock Daywell")
        #expect(unlocked == true)
        #expect(lockManager.isLocked == false)
        #expect(auth.authCallCount == 1)
    }

    @Test("DW-PRIV-004 Authentication failure keeps app locked")
    func authenticationFailureKeepsLocked() async throws {
        let auth = MockBiometricAuthenticator()
        auth.shouldSucceed = false
        let lockManager = AppLockManager(authenticator: auth, timeout: 60)
        lockManager.isAppLockEnabled = true

        let t0 = Date(timeIntervalSince1970: 1000)
        lockManager.sceneDidEnterBackground(at: t0)
        _ = lockManager.sceneWillEnterForeground(at: Date(timeIntervalSince1970: 1100))

        #expect(lockManager.isLocked == true)

        await #expect(throws: DaywellAppLockError.authenticationFailed) {
            _ = try await lockManager.authenticate(reason: "Unlock Daywell")
        }
        #expect(lockManager.isLocked == true)
    }

    @Test("DW-PRIV-004 When app lock is disabled, background timeout never locks app")
    func disabledAppLockNeverLocks() {
        let auth = MockBiometricAuthenticator()
        let lockManager = AppLockManager(authenticator: auth, timeout: 60)
        lockManager.isAppLockEnabled = false

        let t0 = Date(timeIntervalSince1970: 1000)
        lockManager.sceneDidEnterBackground(at: t0)

        // 10 minutes later
        let t1 = Date(timeIntervalSince1970: 1600)
        let needsAuth = lockManager.sceneWillEnterForeground(at: t1)

        #expect(needsAuth == false)
        #expect(lockManager.isLocked == false)
    }

    @Test("DW-PRIV-004 Cold launch with app lock enabled locks immediately")
    func coldLaunchWithAppLockEnabledLocksImmediately() {
        let auth = MockBiometricAuthenticator()
        let lockManager = AppLockManager(authenticator: auth, timeout: 60)

        lockManager.isAppLockEnabled = false
        lockManager.lockOnLaunchIfNeeded()
        #expect(lockManager.isLocked == false)

        lockManager.isAppLockEnabled = true
        lockManager.lockOnLaunchIfNeeded()
        #expect(lockManager.isLocked == true)
    }
}
