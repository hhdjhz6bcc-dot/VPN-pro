import Foundation
import SwiftUI

@MainActor
final class ProfileStore: ObservableObject {
    @Published private(set) var profiles: [VPNProfile] = []
    @Published var selectedProfileID: UUID?
    @Published var connectionState = "Не подключено"

    private let storageKey = "nexora.vpn.profiles"

    init() {
        loadProfiles()
    }

    func add(_ profile: VPNProfile) {
        profiles.insert(profile, at: 0)
        selectedProfileID = profile.id
        saveProfiles()
    }

    func remove(_ profile: VPNProfile) {
        profiles.removeAll { $0.id == profile.id }
        if selectedProfileID == profile.id {
            selectedProfileID = profiles.first?.id
        }
        saveProfiles()
    }

    private func loadProfiles() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let savedProfiles = try? JSONDecoder().decode([VPNProfile].self, from: data) else {
            profiles = []
            return
        }
        profiles = savedProfiles
        if let selectedProfileID, profiles.contains(where: { $0.id == selectedProfileID }) {
            return
        }
        selectedProfileID = profiles.first?.id
    }

    private func saveProfiles() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    // A real tunnel still requires protocol engines and Apple's Network Extension entitlement.
}
