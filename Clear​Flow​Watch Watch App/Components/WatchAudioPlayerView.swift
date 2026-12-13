//
//  WatchAudioPlayerView.swift
//  ClearFlowWatch Watch App
//

import SwiftUI
import AVFoundation

struct WatchAudioPlayerView: View {
    let data: Data
    let duration: Double
    
    @State private var player: AVAudioPlayer?
    @State private var isPlaying: Bool = false
    @State private var currentTime: Double = 0
    @State private var tickTask: Task<Void, Never>?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Button {
                    togglePlayback()
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.caption)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.bordered)
                .tint(.blue)
                .accessibilityLabel(isPlaying ? Text("Pause") : Text("Play"))
                
                Text("\(formatted(currentTime)) / \(formatted(effectiveDuration))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            
            ProgressView(value: min(currentTime, effectiveDuration), total: max(effectiveDuration, 0.01))
                .tint(.blue)
        }
        .padding(.vertical, 8)
        .onDisappear {
            stopTicking()
            player?.stop()
            isPlaying = false
        }
    }
    
    private var effectiveDuration: Double {
        if let player, player.duration > 0 { return player.duration }
        return duration
    }
    
    private func togglePlayback() {
        if isPlaying {
            player?.pause()
            isPlaying = false
            stopTicking()
            return
        }
        
        if player == nil {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
                try AVAudioSession.sharedInstance().setActive(true)
                let newPlayer = try AVAudioPlayer(data: data)
                newPlayer.prepareToPlay()
                player = newPlayer
            } catch {
                print("Failed to create audio player: \(error)")
                return
            }
        }
        
        guard let player else { return }
        player.currentTime = currentTime >= effectiveDuration ? 0 : currentTime
        if player.play() {
            isPlaying = true
            startTicking()
        }
    }
    
    private func startTicking() {
        tickTask?.cancel()
        tickTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(200))
                guard let player else { return }
                currentTime = player.currentTime
                if player.isPlaying == false {
                    isPlaying = false
                    if currentTime >= effectiveDuration - 0.05 {
                        currentTime = 0
                    }
                    return
                }
            }
        }
    }
    
    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
    }
    
    private func formatted(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        let minutes = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", minutes, secs)
    }
}
