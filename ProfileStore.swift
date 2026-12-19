import Foundation
import SwiftUI

@MainActor
final class ProfileStore: ObservableObject {
    @Published private(set) var profiles: [VPNProfile] = []
    @Published var selectedProfileID: UUID?
    @Published var connectionState = "Не подключено"

    func add(_ profile: VPNProfile) {
        profiles.insert(profile, at: 0)
        selectedProfileID = profile.id
    }

    func remove(_ profile: VPNProfile) {
        profiles.removeAll { $0.id == profile.id }
        if selectedProfileID == profile.id { selectedProfileID = profiles.first?.id }
    }

    // Intentionally not wired to a fake "connect" action.
    // A real tunnel must be implemented by the protocol engines + NetworkExtension.
}
