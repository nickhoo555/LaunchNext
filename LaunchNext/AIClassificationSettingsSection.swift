import SwiftUI

struct AIClassificationSettingsSection: View {
    @ObservedObject var appStore: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(appStore.localized(.settingsSectionAI))
                    .font(.headline.weight(.semibold))
                Text(appStore.localized(.aiSectionDescription))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(appStore.localized(.aiCurrentSettingsTitle))
                    .font(.subheadline.weight(.semibold))

                TextField(appStore.localized(.aiEndpointPlaceholder), text: $appStore.aiBaseURL)
                    .textFieldStyle(.roundedBorder)

                SecureField(appStore.localized(.aiApiKeyPlaceholder), text: $appStore.aiAPIKey)
                    .textFieldStyle(.roundedBorder)

                TextField(appStore.localized(.aiModelPlaceholder), text: $appStore.aiModel)
                    .textFieldStyle(.roundedBorder)

                VStack(alignment: .leading, spacing: 6) {
                    Text(appStore.localized(.aiSystemPromptTitle))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    TextEditor(text: $appStore.aiSystemPrompt)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 140)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.secondary.opacity(0.08))
                        )

                    Text(appStore.localized(.aiPromptPlaceholdersHint))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 12) {
                Button(appStore.localized(.aiClassifyUntaggedAppsButton)) {
                    appStore.classifyUntaggedAppsWithAI()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!appStore.hasAIConfiguration || appStore.aiIsClassifying)

                if appStore.aiIsClassifying {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            Toggle(appStore.localized(.aiAutoClassifyNewAppsTitle), isOn: $appStore.aiAutoClassifyNewApps)

            VStack(alignment: .leading, spacing: 8) {
                statusRow(title: appStore.localized(.aiStatusRowTitle), value: appStore.aiConfigurationStatusMessage)
                statusRow(title: appStore.localized(.aiEndpointRowTitle), value: appStore.aiLoadedBaseURL.isEmpty ? appStore.localized(.aiConfigNotLoaded) : appStore.aiLoadedBaseURL)
                statusRow(title: appStore.localized(.aiModelRowTitle), value: appStore.aiLoadedModel.isEmpty ? appStore.localized(.aiConfigNotLoaded) : appStore.aiLoadedModel)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.secondary.opacity(0.08))
            )

            if let error = appStore.aiLastClassificationError, !error.isEmpty {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
        .frame(maxWidth: 760, alignment: .leading)
    }

    @ViewBuilder
    private func statusRow(title: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(width: 90, alignment: .leading)
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
    }
}
