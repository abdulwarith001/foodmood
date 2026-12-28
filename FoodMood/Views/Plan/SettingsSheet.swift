import SwiftUI
import UniformTypeIdentifiers

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    @State private var apiKey = ""
    @State private var model = GroqService.defaultModel
    @State private var availableModels: [String] = []
    @State private var isLoadingModels = false
    @State private var loadModelsError: String?
    @State private var statusText: String?
    @State private var backupURL: URL?
    @State private var showImporter = false
    @State private var backupMessage: String?
    @State private var backupIsError = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Groq AI (Free Tier)") {
                    SecureField("gsk_...", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Model ID", text: $model)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.subheadline.monospaced())

                    HStack {
                        Button {
                            Task { await loadModels() }
                        } label: {
                            if isLoadingModels {
                                HStack(spacing: 8) {
                                    ProgressView()
                                    Text("Loading models...")
                                }
                            } else {
                                Label("Load Models", systemImage: "arrow.clockwise")
                            }
                        }
                        .disabled(isLoadingModels || apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        Spacer()

                        if !availableModels.isEmpty {
                            Menu("Choose (\(availableModels.count))") {
                                ForEach(availableModels, id: \.self) { id in
                                    Button {
                                        model = id
                                    } label: {
                                        if model == id {
                                            Label(id, systemImage: "checkmark")
                                        } else {
                                            Text(id)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    if let loadModelsError {
                        Text(loadModelsError)
                            .font(.caption)
                            .foregroundStyle(FoodMoodTheme.shortfallAlert)
                    }
                }

                Section {
                    Text("Get a free key at console.groq.com. It is stored strictly in your iPhone's Keychain — never hardcoded or uploaded anywhere except Groq when you use Groq AI.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if GroqService.savedAPIKey != nil {
                        Button("Remove Saved Key", role: .destructive) {
                            apiKey = ""
                            GroqService.saveSettings(apiKey: "", model: model)
                            statusText = "Key removed from Keychain."
                        }
                    }
                    if let statusText {
                        Text(statusText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    if let backupURL {
                        ShareLink(
                            item: backupURL,
                            preview: SharePreview("FoodMood Backup", image: Image(systemName: "doc.text"))
                        ) {
                            Label("Export Kitchen & Plans Backup", systemImage: "square.and.arrow.up")
                        }
                    }

                    Button {
                        showImporter = true
                    } label: {
                        Label("Import Backup (JSON)", systemImage: "square.and.arrow.down")
                    }

                    if let backupMessage {
                        Text(backupMessage)
                            .font(.caption)
                            .foregroundStyle(backupIsError ? FoodMoodTheme.shortfallAlert : .secondary)
                    }
                } header: {
                    Text("Backup & Restore")
                } footer: {
                    Text("Saves all your Kitchen prices, custom usage rules, custom meals, bills, and plans as a single JSON file so you never lose your setup.")
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        GroqService.saveSettings(apiKey: apiKey, model: model)
                        dismiss()
                    }
                }
            }
            .onAppear {
                apiKey = GroqService.savedAPIKey ?? ""
                model = GroqService.savedModel
                prepareBackupFile()
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func prepareBackupFile() {
        do {
            let data = try store.exportJSONData()
            let stamp = Date().formatted(.dateTime.year().month(.twoDigits).day(.twoDigits))
            let safeStamp = stamp.replacingOccurrences(of: "/", with: "-")
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("FoodMood-Backup-\(safeStamp).json")
            try data.write(to: url, options: .atomic)
            backupURL = url
        } catch {
            backupMessage = "Could not prepare backup: \(error.localizedDescription)"
            backupIsError = true
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                try store.importJSONData(data)
                backupMessage = "Backup restored (\(store.pricedIngredientCount) Kitchen items, \(store.plans.count) plans)."
                backupIsError = false
                prepareBackupFile()
            } catch {
                backupMessage = "Import failed: \(error.localizedDescription)"
                backupIsError = true
            }
        case .failure(let error):
            backupMessage = "Import cancelled: \(error.localizedDescription)"
            backupIsError = true
        }
    }

    @MainActor
    private func loadModels() async {
        isLoadingModels = true
        loadModelsError = nil
        do {
            availableModels = try await GroqService.fetchAvailableModels(apiKey: apiKey)
            if !availableModels.contains(model), let first = availableModels.first {
                statusText = "Current model is not listed for this key. Tap Choose to pick an active model (e.g. \(first))."
            } else {
                statusText = "Loaded \(availableModels.count) models from Groq."
            }
        } catch {
            loadModelsError = error.localizedDescription
        }
        isLoadingModels = false
    }
}
