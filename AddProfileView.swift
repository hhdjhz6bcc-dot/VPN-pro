import SwiftUI

struct AddProfileView: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss
    @State private var link = ""
    @State private var errorText: String?

    private let purple = Color(red: 0.62, green: 0.34, blue: 0.96)

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.055, green: 0.045, blue: 0.09).ignoresSafeArea()
                VStack(alignment: .leading, spacing: 18) {
                    Text("Вставьте ссылку VLESS, VMess или Trojan")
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
                        Text("Сохранить конфигурацию")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity).padding(.vertical, 16)
                    }
                    .buttonStyle(.borderedProminent).tint(purple)
                    if let errorText {
                        Text(errorText).font(.footnote).foregroundStyle(.red)
                    }
                    Text("WireGuard и OpenVPN добавляются импортом файлов .conf и .ovpn.")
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
        do {
            let profile = try ConfigImporter.parseLink(link)
            store.add(profile)
            dismiss()
        } catch {
            errorText = error.localizedDescription
        }
    }
}
