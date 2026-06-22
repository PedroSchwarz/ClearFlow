//
//  SettingsScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 03/04/26.
//

import SwiftUI
import StoreKit

struct SettingsScreen: View {
    @Environment(\.openURL) var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    
    @AppStorage("useFaceID") private var useFaceID: Bool = true
    
    let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
    @State private var showTutorial: Bool = false
    @State private var showSubscriptionSheet: Bool = false
    @State private var showTagsSheet: Bool = false
    
    var body: some View {
        ScreenBackground {
            Form {
                Section {
                    Button {
                        showTagsSheet = true
                    } label: {
                        Text("Manage tags")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text("Tags")
                        .font(.title)
                }
                
                Section {
                    Toggle("Enable FaceID", isOn: $useFaceID)
                } header: {
                    Text("Security")
                        .font(.title)
                }
                
//                Section {
//                    if subscriptionService.isLoading {
//                        HStack {
//                            ProgressView()
//                            Text("Loading...")
//                                .foregroundStyle(.secondary)
//                        }
//                    } else if subscriptionService.isPremium {
//                        // Active subscription view
//                        VStack(alignment: .leading, spacing: 12) {
//                            HStack {
//                                Text("ClearFlow Premium")
//                                    .font(.headline)
//                                Spacer()
//                                Image(systemName: "checkmark.circle.fill")
//                                    .foregroundStyle(.green)
//                            }
//                            
//                            Text("You have full access to all premium features")
//                                .font(.caption)
//                                .foregroundStyle(.secondary)
//                        }
//                        .padding(.vertical, 8)
//                        
//                        Button("Manage Subscription") {
//                            if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
//                                openURL(url)
//                            }
//                        }
//                        .font(.footnote)
//                        
//                    } else {
//                        // Not subscribed view
//                        VStack(alignment: .leading, spacing: 6) {
//                            HStack {
//                                Image(systemName: "crown.fill")
//                                    .foregroundStyle(.yellow)
//                                Text("ClearFlow Premium - Annual")
//                                    .font(.headline)
//                            }
//                            
//                            Text("Full access to all premium features for 1 year")
//                                .font(.caption)
//                                .foregroundStyle(.secondary)
//                            
//                            if let product = subscriptionService.product {
//                                Text(product.displayPrice + " per year")
//                                    .font(.subheadline)
//                                    .foregroundStyle(.primary)
//                                    .padding(.top, 4)
//                            }
//                            
//                            Button("Tap to check benefits") {
//                                showSubscriptionSheet = true
//                            }
//                            .padding(.top, 8)
//                            .font(.callout)
//                        }
//                        .padding(.vertical, 8)
//                        
//                        Button("Restore Purchases") {
//                            Task {
//                                try? await subscriptionService.restorePurchases()
//                            }
//                        }
//                        .font(.footnote)
//                    }
//                } header: {
//                    Text("Subscriptions")
//                        .font(.title)
//                }
                
                Section {
                    Button {
                        if let url = URL(string: "https://apps.apple.com/br/app/clearflow-tasks-focus/id6761635076?l=en-GB") {
                            openURL(url)
                        }
                    } label: {
                        Text("Rate us on the App Store")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text("Support the App")
                        .font(.title)
                }
                
                Section {
                    Button {
                        showTutorial = true
                    } label: {
                        Text("App Tutorial")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text("Tutorials")
                        .font(.title)
                }
                
                Section {
                    Link(
                        destination: URL(string: "https://clearflow-40c05.web.app/support.html")!
                    ) {
                        Text("Support")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    
                    Link(
                        destination: URL(string: "https://clearflow-40c05.web.app/privacy.html")!
                    ) {
                        Text("Privacy Policy")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    
                    Link(
                        destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
                    ) {
                        Text("Terms of Service")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text("Support & Legal")
                        .font(.title)
                }
                
                VStack {
                    Text("Crafted by Schwarz Software Solutions")
                        .font(.caption)
                        .padding(.top)
                    
                    Text("App Version \(appVersion ?? "1.0.0")")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }
            .scrollIndicators(.hidden)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Settings")
        .sheet(isPresented: $showSubscriptionSheet) {
            SubscriptionSheet()
        }
        .sheet(isPresented: $showTagsSheet) {
            TagsSheet(
                title: String(localized: "manage.tags", defaultValue: "Manage Tags"),
                canAddNewTag: true,
                initialTags: [],
                onDeleteExistingTag: { _ in }
            )
            .presentationDetents([.medium, .large])
        }
        .if(horizontalSizeClass == .regular) {
            $0
            .sheet(isPresented: $showTutorial) {
                TutorialScreen(showActions: false)
            }
        }
        .if(horizontalSizeClass == .compact) {
            $0
            .fullScreenCover(isPresented: $showTutorial) {
                TutorialScreen(showActions: false)
            }
        }
    }
}
