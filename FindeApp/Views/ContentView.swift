import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \StoredItem.updatedAt, order: .reverse) private var storedItems: [StoredItem]
    @StateObject private var viewModel = FinderViewModel()

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                answerCard

                if viewModel.isRecording || !viewModel.liveTranscript.isEmpty {
                    transcriptCard
                }

                inputRow
                microphoneButton
                microphoneHint

                List {
                    if !viewModel.searchResults.isEmpty {
                        Section("Treffer") {
                            ForEach(viewModel.searchResults) { result in
                                StoredItemRow(item: result.item, subtitle: "Trefferqualitaet: \(Int(result.score * 100))%")
                            }
                        }
                    }

                    Section("Gemerkte Dinge") {
                        if storedItems.isEmpty {
                            ContentUnavailableView(
                                "Noch nichts gespeichert",
                                systemImage: "archivebox",
                                description: Text("Sag zum Beispiel: Ich habe die Gürtellochpresse im Gartenhaus an der Werkzeugwand abgelegt.")
                            )
                        } else {
                            ForEach(storedItems) { item in
                                StoredItemRow(item: item, subtitle: item.contextText)
                            }
                            .onDelete(perform: deleteItems)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .padding(.top)
            .navigationTitle("Finde")
        }
    }

    private var answerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(viewModel.statusMessage, systemImage: viewModel.isRecording ? "waveform" : "checkmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            }

            Text(viewModel.lastAnswer)
                .font(.title3)
                .fontWeight(.medium)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal)
    }

    private var transcriptCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Live-Transkript")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(viewModel.liveTranscript.isEmpty ? "Ich hoere zu..." : viewModel.liveTranscript)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(Color.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal)
    }

    private var inputRow: some View {
        HStack {
            TextField("Ablageort speichern oder fragen", text: $viewModel.inputText, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)
                .onSubmit {
                    submitTypedInput()
                }

            Button("Senden", action: submitTypedInput)
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.inputText.trimmedForStorage.isEmpty)
        }
        .padding(.horizontal)
    }

    private var microphoneButton: some View {
        Button {
            viewModel.toggleRecording(modelContext: modelContext, items: storedItems)
        } label: {
            Label(
                viewModel.isRecording ? "Aufnahme stoppen & auswerten" : "Spracheingabe starten",
                systemImage: viewModel.isRecording ? "stop.circle.fill" : "mic.circle.fill"
            )
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }
        .buttonStyle(.borderedProminent)
        .tint(viewModel.isRecording ? .red : .accentColor)
        .padding(.horizontal)
    }

    private var microphoneHint: some View {
        Text(viewModel.isRecording ? "Sprich deinen Satz und tippe danach auf Stoppen, damit Finde ihn verarbeitet." : "Zum Testen im Simulator ist das Textfeld meist zuverlässiger als Sprache.")
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal)
    }

    private func submitTypedInput() {
        viewModel.submitTypedInput(modelContext: modelContext, items: storedItems)
    }

    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(storedItems[index])
        }

        try? modelContext.save()
    }
}

private struct StoredItemRow: View {
    let item: StoredItem
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.name)
                .font(.headline)
            Text(item.locationText)
                .foregroundStyle(.primary)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: StoredItem.self, inMemory: true)
}
