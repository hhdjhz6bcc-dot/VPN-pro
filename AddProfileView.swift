import SwiftUI

struct AddProfileView: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss
    @State private var link = ""
    @State private var errorText: String?
    @State private var isImporting = false

    private let purple = Color(red: 0.64, green: 0.34, blue: 0.98)
    private let background = Color(red: 0.035, green: 0.03, blue: 0.065)

    var body: some View {
        NavigationStack {
            ZStack {
                background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        intro
                        inputCard
                        importButton
                        supportedFormats
                        if let errorText {
                            Label(errorText, systemImage: "exclamationmark.circle.fill")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.red.opacity(0.95))
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.red.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
                        }
                        Spacer(minLength: 20)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 24)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white.opacity(0.8))
                            .frame(width: 36, height: 36)
                            .background(.white.opacity(0.08), in: Circle())
                    }
                }
                ToolbarItem(placement: .principal) {
                    Text("Добавить сервер")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            .toolbarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(purple.opacity(0.16))
                    .frame(width: 58, height: 58)
                Image(systemName: "link")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(purple)
            }
            Text("Подключите свой сервер")
                .font(.system(size: 27, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("Вставьте ссылку на VPN-сервер или HTTPS-подписку. Мы попробуем определить формат автоматически.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.58))
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(3)
        }
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("ССЫЛКА ИЛИ ПОДПИСКА")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.55))
                Spacer()
                Image(systemName: "lock.shield")
                    .foregroundStyle(purple)
            }
            ZStack(alignment: .topLeading) {
                if link.isEmpty {
                    Text("https://… или vless://…")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.28))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 9)
                }
                TextEditor(text: $link)
                    .font(.system(size: 15))
                    .scrollContentBackground(.hidden)
                    .foregroundStyle(.white)
                    .frame(minHeight: 145)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            Rectangle().fill(.white.opacity(0.08)).frame(height: 1)
            HStack(spacing: 8) {
                Image(systemName: "info.circle")
                Text("Ссылка обрабатывается на устройстве")
            }
            .font(.system(size: 11))
            .foregroundStyle(.white.opacity(0.42))
        }
        .padding(17)
        .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.09), lineWidth: 1))
    }

    private var importButton: some View {
        Button(action: importLink) {
            HStack(spacing: 10) {
                if isImporting {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "arrow.down.circle.fill")
                }
                Text(isImporting ? "Загружаем подписку…" : "Добавить сервер")
                    .font(.system(size: 16, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                LinearGradient(colors: [purple, Color(red: 0.43, green: 0.20, blue: 0.78)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 16)
            )
            .shadow(color: purple.opacity(0.24), radius: 16, y: 7)
        }
        .disabled(isImporting || link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        .opacity(link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)
    }

    private var supportedFormats: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("ПОДДЕРЖИВАЕМЫЕ ФОРМАТЫ")
                .font(.system(size: 11, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(.white.opacity(0.48))
            HStack(spacing: 8) {
                formatPill("VLESS")
                formatPill("VMess")
                formatPill("Trojan")
                formatPill("HTTPS")
            }
            Text("Поддержка других форматов будет добавляться в следующих обновлениях.")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.38))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func formatPill(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(purple.opacity(0.95))
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(purple.opacity(0.12), in: Capsule())
            .overlay(Capsule().stroke(purple.opacity(0.22), lineWidth: 1))
    }

    private func importLink() {
        let value = link.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.lowercased().hasPrefix("https://") || value.lowercased().hasPrefix("http://") {
            isImporting = true
            errorText = nil
            Task {
                do {
                    let profiles = try await ConfigImporter.fetchSubscription(value)
                    for profile in profiles.reversed() { store.add(profile) }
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
