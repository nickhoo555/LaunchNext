import SwiftUI

struct TagManagementSettingsSection: View {
    @ObservedObject var appStore: AppStore
    @State private var newTagName: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(appStore.localized(.settingsSectionTags))
                    .font(.headline.weight(.semibold))
                Text(appStore.localized(.tagsSectionDescription))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                TextField(appStore.localized(.tagsNewPlaceholder), text: $newTagName)
                    .textFieldStyle(.roundedBorder)

                Button(appStore.localized(.tagsAddButton)) {
                    let trimmed = newTagName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard appStore.createTag(named: trimmed) else { return }
                    newTagName = ""
                }
                .buttonStyle(.borderedProminent)
                .disabled(newTagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if appStore.appTags.isEmpty {
                Text(appStore.localized(.tagsEmptyState))
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(appStore.appTags, id: \.id) { tag in
                        TagManagementRow(tag: tag, usageCount: appStore.tagUsageCount(tag), appStore: appStore)
                    }
                }
            }
        }
        .frame(maxWidth: 760, alignment: .leading)
    }
}

private struct TagManagementRow: View {
    let tag: AppTagData
    let usageCount: Int
    @ObservedObject var appStore: AppStore
    @State private var draftName: String

    init(tag: AppTagData, usageCount: Int, appStore: AppStore) {
        self.tag = tag
        self.usageCount = usageCount
        self.appStore = appStore
        _draftName = State(initialValue: tag.name)
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "tag.fill")
                .foregroundStyle(Color.accentColor)

            TextField(appStore.localized(.tagsNamePlaceholder), text: $draftName)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    submitRename()
                }

            Text(appStore.localized(.tagsUsageCountFormat, String(usageCount)))
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(minWidth: 72, alignment: .trailing)

            Button(appStore.localized(.tagsSaveButton)) {
                submitRename()
            }
            .buttonStyle(.bordered)
            .disabled(draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draftName == tag.name)

            Button(role: .destructive) {
                _ = appStore.deleteTag(tag)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.bordered)
        }
    }

    private func submitRename() {
        let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard appStore.renameTag(tag, to: trimmed) else { return }
        draftName = trimmed
    }
}
