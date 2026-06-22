//
//  AudioRecorderService.swift
//  ClearFlow
//

import Foundation
import AVFoundation

@MainActor
@Observable
final class AudioRecorderService {
    static let shared = AudioRecorderService()
    
    private(set) var isRecording: Bool = false
    private(set) var currentDuration: Double = 0
    
    private var recorder: AVAudioRecorder?
    private var fileURL: URL?
    private var tickTask: Task<Void, Never>?
    
    private init() {}
    
    var hasPermission: Bool {
        AVAudioApplication.shared.recordPermission == .granted
    }
    
    func requestPermission() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            return true
        case .denied:
            return false
        case .undetermined:
            return await AVAudioApplication.requestRecordPermission()
        @unknown default:
            return false
        }
    }
    
    @discardableResult
    func start() async -> Bool {
        guard await requestPermission() else { return false }
        guard isRecording == false else { return true }
        
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true)
        } catch {
            print("Failed to configure audio session: \(error)")
            return false
        }
        
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("clearflow-recording-\(UUID().uuidString)")
            .appendingPathExtension("m4a")
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 22050,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
            AVEncoderBitRateKey: 32000
        ]
        
        do {
            let newRecorder = try AVAudioRecorder(url: url, settings: settings)
            guard newRecorder.record() else { return false }
            recorder = newRecorder
            fileURL = url
            isRecording = true
            currentDuration = 0
            startTicking()
            return true
        } catch {
            print("Failed to start recorder: \(error)")
            return false
        }
    }
    
    func stop() -> (data: Data, duration: Double)? {
        guard let recorder = recorder, let url = fileURL else { return nil }
        
        let duration = recorder.currentTime
        recorder.stop()
        stopTicking()
        isRecording = false
        currentDuration = 0
        self.recorder = nil
        self.fileURL = nil
        
        defer { try? FileManager.default.removeItem(at: url) }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        
        guard let data = try? Data(contentsOf: url) else { return nil }
        return (data, duration)
    }
    
    func cancel() {
        recorder?.stop()
        if let url = fileURL { try? FileManager.default.removeItem(at: url) }
        stopTicking()
        isRecording = false
        currentDuration = 0
        recorder = nil
        fileURL = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    
    private func startTicking() {
        tickTask?.cancel()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard let self else { return }
                if let time = self.recorder?.currentTime {
                    self.currentDuration = time
                }
            }
        }
    }
    
    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
    }
}
