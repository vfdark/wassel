//
//  LiveRecognitionManager.swift
//  WaslMLTest
//
//  Created by wateen Alrumayh on 23/12/2026.
//

//
//  LiveRecognitionManager.swift
//  WaslMLTest
//
import Foundation
import UIKit
import CoreMedia
import Combine

nonisolated final class LiveRecognitionManager: ObservableObject, @unchecked Sendable {

    // MARK: - UI State

    @MainActor @Published private(set) var recognizedWords: [String] = []
    @MainActor @Published private(set) var suggestions: [String] = []
    @MainActor @Published private(set) var confirmedWords: [String] = []

    @MainActor @Published private(set) var translation = ""
    @MainActor @Published private(set) var translationMethod: TranslationMethod = .unknown
    @MainActor @Published private(set) var alternatives: [String] = []

    @MainActor @Published private(set) var status = "Initializing..."
    @MainActor @Published private(set) var isReady = false
    @MainActor @Published private(set) var initializationFailed = false

    @MainActor @Published private(set) var extractionFPS: Double = 0
    @MainActor @Published private(set) var inferenceTime: Double = 0

    @MainActor @Published private(set) var hasHands = false
    @MainActor @Published private(set) var hasBody = false
    @MainActor @Published private(set) var hasFace = false

    // MARK: - ML Components

    private var extractor: PoseExtractor?
    private var recognizer: SignRecognitionManager?
    private var translator: TranslationManager?

    private let processingQueue = DispatchQueue(
        label: "wasl.recognition.processing",
        qos: .userInitiated
    )

    private let inferenceQueue = DispatchQueue(
        label: "wasl.recognition.inference",
        qos: .userInitiated
    )

    private let extractionQueue = DispatchQueue(
        label: "wasl.recognition.extraction",
        qos: .userInitiated
    )

    // MARK: - Python Settings

    private let windowSeconds = 3.0
    private let updateSeconds = 0.5
    private let referenceFPS = 30.0
    private let maximumSamples = 250

    private var generation = 0
    private var earliestSample = 0.0
    private var isProcessing = false

    // MARK: - Frame Buffer

    private struct Sample {
        let timestamp: Double
        let frame: PoseFrame
    }

    private struct CameraFrame {
        let timestamp: Double
        let buffer: CMSampleBuffer
        let orientation: UIImage.Orientation
    }

    private var samples: [Sample] = []

    private let frameLock = NSLock()
    private var latestFrame: CameraFrame?
    private var acceptsFrames = false
    private var lastExtractedTimestamp = -1.0

    private var acceptedWords: [String] = []
    private var pendingWords: [String] = []
    private var availableSuggestions: [String] = []
    private var previousPrediction: [String] = []    // MARK: - Initialization

    @MainActor init() {

        processingQueue.async { [weak self] in

            guard let self else { return }

            do {

                self.extractor = try PoseExtractor()
                self.recognizer = try SignRecognitionManager()
                self.translator = try TranslationManager()

                DispatchQueue.main.async {
                    self.isReady = true
                    self.status = "Ready"
                }

                self.scheduleExtraction(after: 0)
                self.scheduleInference(after: 0)

            } catch {
                DispatchQueue.main.async { self.initializationFailed = true }
                self.publishStatus(
                    error.localizedDescription
                )
            }
        }
    }

    // MARK: - Receive Latest Camera Frame

    func processFrame(
        _ sampleBuffer: CMSampleBuffer,
        orientation: UIImage.Orientation = .up
    ) {

        let timestamp = ProcessInfo.processInfo.systemUptime

        frameLock.lock()

        defer { frameLock.unlock() }
        guard acceptsFrames else { return }
        latestFrame = CameraFrame(
            timestamp: timestamp,
            buffer: sampleBuffer,
            orientation: orientation
        )
    }

    func setActive(_ active: Bool) {
        frameLock.lock()
        defer { frameLock.unlock() }
        guard acceptsFrames != active else { return }
        acceptsFrames = active
        latestFrame = nil
        processingQueue.async {
            self.isProcessing = active
            self.invalidatePendingFrames()
            if !active { DispatchQueue.main.async { self.hasHands = false } }
        }
    }

    // Translate a user-selected sequence using Arob's full sentence rules.
    func translateSelection(_ words: [String], completion: @escaping @MainActor (String) -> Void) {
        processingQueue.async {
            guard let translator = self.translator else { return }
            let translated = translator.translate(words: words).text
            DispatchQueue.main.async { completion(translated) }
        }
    }

    private func invalidatePendingFrames() {
        generation += 1
        earliestSample = ProcessInfo.processInfo.systemUptime
        samples.removeAll()
        pendingWords.removeAll()
        previousPrediction.removeAll()
        availableSuggestions.removeAll()
        publishSentence()
    }

    // MARK: - Independent Extraction

    private func scheduleExtraction(after delay: Double) {

        extractionQueue.asyncAfter(
            deadline: .now() + delay
        ) { [weak self] in

            self?.extractLatestFrame()
        }
    }

    private func extractLatestFrame() {

        frameLock.lock()
        let item = latestFrame
        frameLock.unlock()

        guard let item,
              item.timestamp > lastExtractedTimestamp
        else {
            scheduleExtraction(after: 0.01)
            return
        }

        guard let extractor else {
            return
        }

        lastExtractedTimestamp = item.timestamp

        do {

            let frame = try extractor.extract(
                sampleBuffer: item.buffer,
                orientation: item.orientation,
                timestamp: Int(item.timestamp * 1000)
            )

            let sample = Sample(
                timestamp: item.timestamp,
                frame: frame
            )

            processingQueue.async {

                guard self.isProcessing, sample.timestamp >= self.earliestSample else { return }
                self.samples.append(sample)

                if self.samples.count > self.maximumSamples {

                    self.samples.removeFirst(
                        self.samples.count - self.maximumSamples
                    )
                }

                self.samples.removeAll {
                    $0.timestamp <
                    sample.timestamp - self.windowSeconds
                }

                self.updateTrackingStatus(frame)
            }

            scheduleExtraction(after: 0)

        } catch {

            publishStatus(error.localizedDescription)
            scheduleExtraction(after: 0.1)
        }
    }

    // MARK: - Independent Inference

    private func scheduleInference(after delay: Double) {

        processingQueue.asyncAfter(
            deadline: .now() + delay
        ) { [weak self] in

            self?.inferLive()
        }
    }

    private func inferLive() {

        guard let recognizer else { return }
        guard isProcessing else {
            scheduleInference(after: 0.2)
            return
        }

        // Body position is normalized from the first frame, so it must contain a body.
        let snapshot = Array(samples.drop { !$0.frame.hasBody })
        let currentGeneration = generation

        let now = ProcessInfo.processInfo.systemUptime

        // Same minimum samples, duration and freshness
        // as Python.

        guard snapshot.count >= 8,
              let first = snapshot.first,
              let last = snapshot.last,
              last.timestamp - first.timestamp >= 1.5,
              now - last.timestamp <= 2
        else {

            publishStatus("Collecting frames...")
            scheduleInference(after: 0.15)
            return
        }

        // Same recent detection window as Python.

        let recent = snapshot.filter {
            $0.timestamp >= last.timestamp - 1
        }

        let recentHasHands = recent.contains { sample in

            sample.frame.points.prefix(42).contains {
                $0.contains { $0 != 0 }
            }
        }

        let recentHasBody = recent.contains { sample in

            sample.frame.points.suffix(33).contains {
                $0.contains { $0 != 0 }
            }
        }

        guard recentHasHands && recentHasBody else {

            // Keep capturing: retain the last second so the start of the next
            // sign is included, and drop older frames from the previous sign.
            samples.removeAll { $0.timestamp < last.timestamp - 1 }

            publishStatus("Waiting for hands...")

            scheduleInference(after: 0.2)
            return
        }

        // Same FPS formula as Python.

        let duration = last.timestamp - first.timestamp

        let fps = Double(snapshot.count) / duration

        DispatchQueue.main.async {
            self.extractionFPS = fps
        }

        guard fps >= 5 else {

            publishStatus("Low extraction FPS")

            scheduleInference(after: 0.5)
            return
        }

        let raw = resample(samples: snapshot)

        publishStatus("Recognizing...")

        let started = ProcessInfo.processInfo.systemUptime

        inferenceQueue.async { [weak self] in

            guard let self else { return }

            do {

                let pose = try PosePreprocessor.prepare(
                    raw: raw
                )

                let words = try recognizer.recognize(
                    pose: pose
                )

                let elapsed =
                    ProcessInfo.processInfo.systemUptime
                    - started

                self.processingQueue.async {

                    if currentGeneration == self.generation {

                        let confirmed = words.filter { self.previousPrediction.contains($0) }
                        self.previousPrediction = words

                        if !confirmed.isEmpty {
                            self.pendingWords = confirmed

                            var recentSuggestions: [String] = []

                            for word in confirmed + self.availableSuggestions {
                                if !recentSuggestions.contains(word) {
                                    recentSuggestions.append(word)
                                }

                                if recentSuggestions.count >= 8 {
                                    break
                                }
                            }

                            self.availableSuggestions = recentSuggestions
                        }

                        let pending = self.pendingWords
                        let options = self.availableSuggestions

                        DispatchQueue.main.async {

                            self.recognizedWords = pending
                            self.suggestions = options
                            self.inferenceTime = elapsed
                            self.status = "Ready"
                        }
                    }

                    // Same delay as Python:
                    // max(0.1, UPDATE_SECONDS - elapsed)

                    self.scheduleInference(
                        after: max(
                            0.1,
                            self.updateSeconds - elapsed
                        )
                    )
                }

            } catch {

                self.publishStatus(error.localizedDescription)
                self.scheduleInference(after: 0.5)
            }
        }
    }

    // MARK: - Python Resampling

    private func resample(
        samples: [Sample]
    ) -> [[[Float]]] {

        guard let first = samples.first,
              let last = samples.last
        else {
            return []
        }

        let interval = 1.0 / referenceFPS

        var result: [[[Float]]] = []

        var step = 0
        var index = 0

        while true {

            let target =
                first.timestamp + Double(step) * interval

            guard target < last.timestamp + 0.000001 else {
                break
            }

            while index + 1 < samples.count {

                let currentDistance = abs(
                    samples[index].timestamp - target
                )

                let nextDistance = abs(
                    samples[index + 1].timestamp - target
                )

                // Python selects the earlier frame
                // when distances are equal.

                if nextDistance < currentDistance {

                    index += 1

                } else {

                    break
                }
            }

            result.append(
                samples[index].frame.points
            )

            step += 1
        }

        return result
    }

    // MARK: - Accept Full Prediction

    func acceptPrediction() {

        processingQueue.async {

            self.generation += 1
            self.samples.removeAll()

            self.acceptedWords.append(
                contentsOf: self.pendingWords
            )

            self.pendingWords.removeAll()
            self.availableSuggestions.removeAll()

            self.publishSentence()
            self.publishStatus("Collecting frames...")
        }
    }

    // MARK: - Add Single Word

    func addWord(_ word: String) {

        processingQueue.async {

            self.acceptedWords.append(word)

            self.publishSentence()
        }
    }

    // MARK: - Delete Last Word

    func deleteLastWord() {

        processingQueue.async {

            if !self.acceptedWords.isEmpty {

                self.acceptedWords.removeLast()
            }

            self.publishSentence()
        }
    }

    // MARK: - Clear Suggestions

    func clearSuggestions() {
        processingQueue.async { self.invalidatePendingFrames() }
    }

    // MARK: - Reset Sentence

    func resetSentence() {

        processingQueue.async {

            self.generation += 1
            self.samples.removeAll()

            self.acceptedWords.removeAll()
            self.pendingWords.removeAll()
            self.availableSuggestions.removeAll()

            self.publishSentence()
            self.publishStatus("Collecting frames...")
        }
    }

    // MARK: - Publish Translation

    private func publishSentence() {

        let words = acceptedWords
        let pending = pendingWords
        let options = availableSuggestions

        let result = translator?.translate(
            words: words
        )

        DispatchQueue.main.async {

            self.confirmedWords = words
            self.recognizedWords = pending
            self.suggestions = options

            self.translation = result?.text ?? ""

            self.translationMethod =
                result?.method ?? .unknown

            self.alternatives =
                result?.alternatives ?? []
        }
    }

    // MARK: - Tracking Status

    private func updateTrackingStatus(
        _ frame: PoseFrame
    ) {

        DispatchQueue.main.async {

            self.hasHands = frame.hasHands
            self.hasBody = frame.hasBody
            self.hasFace = frame.hasFace
        }
    }

    private func publishStatus(
        _ message: String
    ) {

        DispatchQueue.main.async {

            self.status = message
        }
    }
}
