import AVFoundation
import Foundation
import Speech

enum SpeechServiceError: LocalizedError {
    case speechRecognitionDenied
    case microphoneDenied
    case recognizerUnavailable
    case audioEngineUnavailable

    var errorDescription: String? {
        switch self {
        case .speechRecognitionDenied:
            return "Die Spracherkennung ist nicht erlaubt. Bitte aktiviere sie in den iOS-Einstellungen."
        case .microphoneDenied:
            return "Der Mikrofonzugriff ist nicht erlaubt. Bitte aktiviere ihn in den iOS-Einstellungen."
        case .recognizerUnavailable:
            return "Die deutsche Spracherkennung ist gerade nicht verfügbar."
        case .audioEngineUnavailable:
            return "Die Audioaufnahme konnte nicht gestartet werden."
        }
    }
}

@MainActor
final class SpeechService: ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var liveTranscript = ""

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "de-DE"))
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    func requestPermissions() async throws {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }

        guard speechStatus == .authorized else {
            throw SpeechServiceError.speechRecognitionDenied
        }

        let microphoneAllowed = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { allowed in
                continuation.resume(returning: allowed)
            }
        }

        guard microphoneAllowed else {
            throw SpeechServiceError.microphoneDenied
        }
    }

    func startTranscribing(
        contextualStrings: [String] = [],
        onPartial: @escaping (String) -> Void,
        onFinal: @escaping (String) -> Void
    ) throws {
        stopTranscribing()

        guard let recognizer, recognizer.isAvailable else {
            throw SpeechServiceError.recognizerUnavailable
        }

        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.taskHint = .dictation
        request.contextualStrings = speechContext(from: contextualStrings)
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        recognitionRequest = request

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1_024, format: recordingFormat) { [weak request] buffer, _ in
            guard buffer.frameLength > 0 else {
                return
            }

            request?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        isRecording = true
        liveTranscript = ""

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                guard let self else { return }

                if let result {
                    let transcript = result.bestTranscription.formattedString
                    self.liveTranscript = transcript
                    onPartial(transcript)

                    if result.isFinal {
                        self.stopTranscribing()
                        onFinal(transcript)
                    }
                }

                if error != nil {
                    self.stopTranscribing()
                }
            }
        }
    }

    func stopTranscribing() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }

        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
        isRecording = false
    }

    private func speechContext(from contextualStrings: [String]) -> [String] {
        let defaultVocabulary = [
            "Finde",
            "Gürtellochpresse",
            "Guertellochpresse",
            "Lochzange",
            "Presse",
            "Gartenhaus",
            "Werkzeugwand",
            "Werkzeug",
            "Akkuschrauber",
            "Kellerregal",
            "Reisepass",
            "Schublade"
        ]

        return (defaultVocabulary + contextualStrings)
            .map(\.trimmedForStorage)
            .filter { !$0.isEmpty }
            .uniquedPreservingOrder()
    }
}
