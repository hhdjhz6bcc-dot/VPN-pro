import SwiftUI

struct AddProfileView: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss
    @State private var link = ""
    @State private var errorText: String?
    @State private var isImporting = false

    private let purple = Color(red: 0.62, green: 0.34, blue: 0.96)

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.055, green: 0.045, blue: 0.09).ignoresSafeArea()
                VStack(alignment: .leading, spacing: 18) {
                    Text("Вставьте ссылку сервера или HTTPS-подписку")
                        .font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.8))
                    TextEditor(text: $link)
                        .scrollContentBackground(.hidden)
                        .padding(12)
                        .frame(minHeight: 150)
                        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.1)))
                        .foregroundStyle(.white)
                    Button {
                        importLink()
                    } label: {
                        Text(isImporting ? "Загрузка..." : "Сохранить конфигурацию")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity).padding(.vertical, 16)
                    }
                    .buttonStyle(.borderedProminent).tint(purple)
                    .disabled(isImporting)
                    if let errorText {
                        Text(errorText).font(.footnote).foregroundStyle(.red)
                    }
                    Text("Поддерживаются VLESS, VMess, Trojan и HTTPS-подписки. WireGuard/OpenVPN — импортом файлов.")
                        .font(.footnote).foregroundStyle(.white.opacity(0.45))
                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Новый сервер")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { dismiss() }.tint(purple)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func importLink() {
        let value = link.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.lowercased().hasPrefix("https://") || value.lowercased().hasPrefix("http://") {
            isImporting = true
            errorText = nil
            Task {
                do {
                    let profiles = try await ConfigImporter.fetchSubscription(value)
                    for profile in profiles.reversed() {
                        store.add(profile)
                    }
                    isImporting = false
                    dismiss()
                } catch {
                    isImporting = false
                    errorText = error.localizedDescription
                }
            }
        } else {
            do {
                let profile = try ConfigImporter.parseLink(value)
                store.add(profile)
                dismiss()
            } catch {
                errorText = error.localizedDescription
            }
        }
    }
}
