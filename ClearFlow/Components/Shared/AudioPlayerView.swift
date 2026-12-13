//
//  AudioPlayerView.swift
//  ClearFlow
//

import SwiftUI
import AVFoundation

struct AudioPlayerView: View {
    let data: Data
    let duration: Double
    let onDeleteAudio: (() -> Void)?
    
    @State private var player: AVAudioPlayer?
    @State private var isPlaying: Bool = false
    @State private var currentTime: Double = 0
    @State private var tickTask: Task<Void, Never>?
    
    var body: some View {
        VStack {
            HStack(spacing: 12) {
                Button {
                    togglePlayback()
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 28, height: 28)
                }
                .buttonBorderShape(.circle)
                .buttonStyle(.glass)
                .accessibilityLabel(isPlaying ? Text("Pause") : Text("Play"))
                .accessibilityAddTraits(.startsMediaSession)
                
                VStack(alignment: .leading, spacing: 8) {
                    Slider(
                        value: Binding(
                            get: { currentTime },
                            set: { newValue in
                                currentTime = newValue
                                player?.currentTime = newValue
                            }
                        ),
                        in: 0...max(effectiveDuration, 0.01)
                    )
                    .accessibilityLabel("Playback position")
                    .accessibilityValue(Text(verbatim: "\(formatted(currentTime)) / \(formatted(effectiveDuration))"))
                    
                    HStack {
                        Text(formatted(currentTime))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        
                        Spacer()
                        
                        Text(formatted(effectiveDuration))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityHidden(true)
                }
                
                if let onDelete = onDeleteAudio {
                    Button {
                        onDelete()
                    } label: {
                        Label("Remove Audio Note", systemImage: "trash")
                            .labelStyle(.iconOnly)
                            .foregroundStyle(.red)
                            .frame(width: 28, height: 28)
                    }
                    .buttonBorderShape(.circle)
                    .buttonStyle(.glass)
                    .tint(.red)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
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
                try? await Task.sleep(for: .milliseconds(100))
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

#Preview {
    AudioPlayerView(data: Data(), duration: 12, onDeleteAudio: nil)
        .padding()
}
