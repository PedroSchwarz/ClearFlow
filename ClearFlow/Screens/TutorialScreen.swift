//
//  TutorialScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 10/05/26.
//

import SwiftUI

enum TutorialPage {
    case page1
    case page2
    case page3
    case page4
    case page5
}

struct TutorialScreen: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("showTutorial") private var showTutorial: Bool = true
    
    @State private var currentPage: TutorialPage = .page1
    
    let showActions: Bool
    
    var body: some View {
        NavigationStack {
            TabView(selection: $currentPage) {
                TutorialPage1()
                    .tag(TutorialPage.page1)
                
                TutorialPage2(isActive: currentPage == .page2)
                    .tag(TutorialPage.page2)
                
                TutorialPage4(isActive: currentPage == .page4)
                    .tag(TutorialPage.page4)
                
                TutorialPage3(isActive: currentPage == .page3)
                    .tag(TutorialPage.page3)
                
                TutorialPage5(isActive: currentPage == .page5, showActions: showActions) {
                    showTutorial = false
                }
                .tag(TutorialPage.page5)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .navigationTitle("Welcome to ClearFlow")
            .toolbar {
                if showActions, currentPage != .page5 {
                    Button {
                        showTutorial = false
                    } label: {
                        Text("Skip")
                    }
                } else if showActions == false {
                    Button(role: .close) { dismiss() }
                }
            }
        }
    }
}

#Preview {
    TutorialScreen(showActions: true)
}

struct TutorialPage1: View {
    @State private var animate: Bool = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            Button { } label: {
                Label("Add Task", systemImage: "plus")
            }
            .labelStyle(.iconOnly)
            .buttonBorderShape(.circle)
            .buttonStyle(.glass)
            .controlSize(.extraLarge)
            .overlay(alignment: .bottomTrailing, content: {
                Image(systemName: "hand.point.up.left")
            })
            .accessibilityHidden(true)
            .opacity(animate ? 1 : 0)
            .animation(.easeOut(duration: 1).delay(0.25), value: animate)
            
            Text("Tap the **+** button to create a task. Add a title, notes, checklist steps, and set a due time to stay on track.")
                .font(.body)
                .multilineTextAlignment(.center)
                .opacity(animate ? 1 : 0)
                .animation(.easeOut(duration: 1).delay(0.5), value: animate)
            
            Spacer()
        }
        .padding()
        .onAppear { animate = true }
    }
}

struct TutorialPage2: View {
    @State private var animate: Bool = false
    
    var isActive: Bool = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("Research options")
                        .strikethrough()
                }
                
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("Compare prices")
                        .strikethrough()
                }
                
                HStack(spacing: 12) {
                    Image(systemName: "circle")
                        .foregroundStyle(.secondary)
                    Text("Make a decision")
                }
            }
            .font(.body)
            .padding()
            .glassEffect(in: .rect(cornerRadius: 16))
            .accessibilityHidden(true)
            .opacity(animate ? 1 : 0)
            .animation(.easeOut(duration: 1).delay(0.5), value: animate)
            
            Text("Break tasks into **checklist steps** to track your progress. Check items off as you go — your progress bar updates in real time.")
                .font(.body)
                .multilineTextAlignment(.center)
                .opacity(animate ? 1 : 0)
                .animation(.easeOut(duration: 1).delay(1), value: animate)
            
            Spacer()
        }
        .padding()
        .onChange(of: isActive) { oldValue, newValue in
            if newValue && animate == false { animate = true }
        }
    }
}

struct TutorialPage3: View {
    @State private var animate: Bool = false
    
    var isActive: Bool = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            HStack(spacing: 40) {
                VStack(spacing: 8) {
                    Button { } label: {
                        Image(systemName: "checkmark")
                    }
                    .buttonBorderShape(.circle)
                    .buttonStyle(.glassProminent)
                    .controlSize(.extraLarge)
                    .tint(.green)
                    
                    Button { } label: {
                        Image(systemName: "pencil")
                    }
                    .buttonBorderShape(.circle)
                    .buttonStyle(.glassProminent)
                    .controlSize(.extraLarge)
                    .tint(.blue)
                }
                .opacity(animate ? 1 : 0)
                .animation(.easeOut(duration: 1).delay(0.5), value: animate)
                
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.clear)
                    .frame(width: 200, height: 80)
                    .glassEffect(in: .rect(cornerRadius: 16))
                    .overlay {
                        LinearGradient(
                            colors: [.clear, Color(.systemBackground)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    }
                    .opacity(animate ? 1 : 0)
                    .animation(.easeOut(duration: 1).delay(0.5), value: animate)
            }
            .accessibilityHidden(true)
            
            HStack(spacing: 40) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.clear)
                    .frame(width: 200, height: 80)
                    .glassEffect(in: .rect(cornerRadius: 16))
                    .overlay {
                        LinearGradient(
                            colors: [.clear, Color(.systemBackground)],
                            startPoint: .trailing,
                            endPoint: .leading
                        )
                    }
                    .opacity(animate ? 1 : 0)
                    .animation(.easeOut(duration: 1).delay(0.75), value: animate)
                
                Button { } label: {
                    Image(systemName: "trash")
                }
                .buttonBorderShape(.circle)
                .buttonStyle(.glassProminent)
                .controlSize(.extraLarge)
                .tint(.red)
                .opacity(animate ? 1 : 0)
                .animation(.easeOut(duration: 1).delay(0.75), value: animate)
            }
            .accessibilityHidden(true)
            
            Text("Swipe right on any task to **complete** or **edit** it. Swipe left to **delete**. Quick actions, right at your fingertips.")
                .font(.body)
                .multilineTextAlignment(.center)
                .opacity(animate ? 1 : 0)
                .animation(.easeOut(duration: 1).delay(1), value: animate)
            
            Spacer()
        }
        .padding()
        .onChange(of: isActive) { oldValue, newValue in
            if newValue && animate == false { animate = true }
        }
    }
}

struct TutorialPage4: View {
    @State private var animate: Bool = false
    
    var isActive: Bool = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            HStack(spacing: 24) {
                Image(systemName: "photo.fill")
                    .opacity(animate ? 1 : 0)
                    .animation(.easeOut(duration: 1).delay(0.25), value: animate)
                
                Image(systemName: "doc.text.fill")
                    .opacity(animate ? 1 : 0)
                    .animation(.easeOut(duration: 1).delay(0.5), value: animate)
                
                Image(systemName: "paperclip")
                    .opacity(animate ? 1 : 0)
                    .animation(.easeOut(duration: 1).delay(0.75), value: animate)
            }
            .padding()
            .glassEffect(in: .rect(cornerRadius: 16))
            .opacity(animate ? 1 : 0)
            .animation(.easeOut(duration: 1).delay(0.25), value: animate)
            .accessibilityHidden(true)
            
            Text("Attach **images** and **PDF documents** to any task. Keep references, receipts, or visual notes right where you need them.")
                .font(.body)
                .multilineTextAlignment(.center)
                .opacity(animate ? 1 : 0)
                .animation(.easeOut(duration: 1).delay(1), value: animate)
            
            Spacer()
        }
        .padding()
        .onChange(of: isActive) { oldValue, newValue in
            if newValue && animate == false { animate = true }
        }
    }
}

struct TutorialPage5: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @State private var animate: Bool = false
    
    var isActive: Bool = false
    let showActions: Bool
    let onFinish: () -> Void
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    Image(systemName: "iphone")
                        .font(.title)
                    
                    Image(systemName: "arrow.trianglehead.2.clockwise.rotate.90.icloud.fill")
                        .font(.system(size: 32))
                        .symbolRenderingMode(.hierarchical)
                        .symbolEffect(.pulse.byLayer, options: .repeat(.continuous), isActive: reduceMotion == false)
                    
                    Image(systemName: "ipad")
                        .font(.title)
                }
                .opacity(animate ? 1 : 0)
                .animation(.easeOut(duration: 1).delay(0.5), value: animate)
                .accessibilityHidden(true)
            }
            
            Text("Your tasks are stored locally and **synced across all your devices** with iCloud. Everything stays up to date, automatically.")
                .font(.body)
                .multilineTextAlignment(.center)
                .opacity(animate ? 1 : 0)
                .animation(.easeOut(duration: 1).delay(1), value: animate)
            
            if showActions {
                Spacer()
                
                Button {
                    onFinish()
                } label: {
                    Text("Get Started")
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .buttonStyle(.glass)
                .opacity(animate ? 1 : 0)
                .animation(.easeOut(duration: 1).delay(1), value: animate)
            }
            
            Spacer()
        }
        .padding()
        .onChange(of: isActive) { oldValue, newValue in
            if newValue && animate == false { animate = true }
        }
    }
}
