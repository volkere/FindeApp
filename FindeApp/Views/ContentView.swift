import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \StoredItem.updatedAt, order: .reverse) private var storedItems: [StoredItem]
    @StateObject private var viewModel = FinderViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    answerCard

                    if viewModel.isRecording || !viewModel.liveTranscript.isEmpty {
                        transcriptCard
                    }

                    rememberCard
                    findCard
                    typedInputCard
                    resultsSection
                    savedItemsSection
                }
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Finde")
        }
    }

    private var answerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(viewModel.statusMessage, systemImage: viewModel.isRecording ? "waveform" : "checkmark.circle")
                .font(.headline)
                .foregroundStyle(viewModel.isRecording ? .red : .secondary)

            Text(viewModel.lastAnswer)
                .font(.title3)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(viewModel.understandingMode)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .background(.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal)
    }

    private var transcriptCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Ich habe verstanden:")
                .font(.headline)
            Text(viewModel.liveTranscript.isEmpty ? "Ich hoere zu..." : viewModel.liveTranscript)
                .font(.title3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(20)
        .background(Color.blue.opacity(0.10), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal)
    }

    private var rememberCard: some View {
        ActionCard(
            number: "1",
            title: "Ort merken",
            description: "Sprich, wo du einen Gegenstand abgelegt hast.",
            example: "Beispiel: Die Presse liegt im Gartenhaus.",
            buttonTitle: viewModel.isRecording && viewModel.recordingMode == .automatic ? "Stoppen und merken" : "Ort per Sprache merken",
            systemImage: viewModel.isRecording && viewModel.recordingMode == .automatic ? "stop.circle.fill" : "mic.circle.fill",
            tint: viewModel.isRecording && viewModel.recordingMode == .automatic ? .red : .blue,
            isDisabled: viewModel.isRecording && viewModel.recordingMode != .automatic
        ) {
            viewModel.toggleRecording(modelContext: modelContext, items: storedItems)
        }
    }

    private var findCard: some View {
        ActionCard(
            number: "2",
            title: "Etwas suchen",
            description: "Sprich einfach deine Frage. Finde sucht direkt in deinen gemerkten Dingen.",
            example: "Beispiel: Wo ist die Presse?",
            buttonTitle: viewModel.isRecording && viewModel.recordingMode == .question ? "Stoppen und suchen" : "Frage per Sprache stellen",
            systemImage: viewModel.isRecording && viewModel.recordingMode == .question ? "stop.circle.fill" : "questionmark.circle.fill",
            tint: viewModel.isRecording && viewModel.recordingMode == .question ? .red : .green,
            isDisabled: viewModel.isRecording && viewModel.recordingMode != .question
        ) {
            viewModel.toggleQuestionRecording(modelContext: modelContext, items: storedItems)
        }
    }

    private var typedInputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Oder eintippen")
                .font(.title3)
                .fontWeight(.semibold)

            Text("Das ist im Simulator oft zuverlaessiger als Sprache.")
                .font(.body)
                .foregroundStyle(.secondary)

            TextField("Zum Beispiel: Wo ist die Presse?", text: $viewModel.inputText, axis: .vertical)
                .font(.title3)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)
                .onSubmit {
                    submitTypedInput()
                }

            Button(action: submitTypedInput) {
                Label("Eingabe verarbeiten", systemImage: "arrow.right.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.inputText.trimmedForStorage.isEmpty)
        }
        .padding(20)
        .background(.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal)
    }

    @ViewBuilder
    private var resultsSection: some View {
        if !viewModel.searchResults.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Gefundene Treffer")
                    .font(.title2)
                    .fontWeight(.bold)
                    .padding(.horizontal)

                ForEach(viewModel.searchResults) { result in
                    StoredItemRow(item: result.item, subtitle: "Trefferqualitaet: \(Int(result.score * 100))%")
                        .padding(16)
                        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .padding(.horizontal)
                }
            }
        }
    }

    private var savedItemsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Gemerkte Dinge")
                .font(.title2)
                .fontWeight(.bold)
                .padding(.horizontal)

            if storedItems.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "archivebox")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("Noch nichts gespeichert")
                        .font(.headline)
                    Text("Tippe auf \"Ort per Sprache merken\" und sage zum Beispiel: Die Presse liegt im Gartenhaus.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal)
            } else {
                ForEach(storedItems) { item in
                    HStack(alignment: .top, spacing: 12) {
                        StoredItemRow(item: item, subtitle: item.contextText)
                        Spacer()
                        Button(role: .destructive) {
                            deleteItem(item)
                        } label: {
                            Image(systemName: "trash")
                                .font(.title3)
                        }
                        .accessibilityLabel("\(item.name) loeschen")
                    }
                    .padding(16)
                    .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(.horizontal)
                }
            }
        }
    }

    private func submitTypedInput() {
        viewModel.submitTypedInput(modelContext: modelContext, items: storedItems)
    }

    private func deleteItem(_ item: StoredItem) {
        modelContext.delete(item)
        try? modelContext.save()
    }
}

private struct ActionCard: View {
    let number: String
    let title: String
    let description: String
    let example: String
    let buttonTitle: String
    let systemImage: String
    let tint: Color
    let isDisabled: Bool
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text(number)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(tint, in: Circle())

                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)
            }

            Text(description)
                .font(.body)
                .foregroundStyle(.primary)

            Text(example)
                .font(.callout)
                .foregroundStyle(.secondary)

            Button(action: action) {
                Label(buttonTitle, systemImage: systemImage)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(tint)
            .disabled(isDisabled)
        }
        .padding(20)
        .background(.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal)
    }
}

private struct StoredItemRow: View {
    let item: StoredItem
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(item.name)
                .font(.headline)
            Text(item.locationText)
                .font(.body)
                .foregroundStyle(.primary)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: StoredItem.self, inMemory: true)
}
