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
    
    let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
//    @State private var showTutorial: Bool = false
//    @State private var showPremiumTutorial: Bool = false
    @State private var showSubscriptionSheet:Bool = false
    
    var body: some View {
        ScreenBackground {
            Form {
                Section {
                    if subscriptionService.isLoading {
                        HStack {
                            ProgressView()
                            Text("Loading...")
                                .foregroundStyle(.secondary)
                        }
                    } else if subscriptionService.isPremium {
                        // Active subscription view
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("LifeFlow Premium")
                                    .font(.headline)
                                Spacer()
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            }
                            
                            Text("You have full access to all premium features")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 8)
                        
                        Button("Manage Subscription") {
                            if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                                UIApplication.shared.open(url)
                            }
                        }
                        .font(.footnote)
                        
                    } else {
                        // Not subscribed view
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: "crown.fill")
                                    .foregroundStyle(.yellow)
                                Text("ClearFlow Premium - Annual")
                                    .font(.headline)
                            }
                            
                            Text("Full access to all premium features for 1 year")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            if let product = subscriptionService.product {
                                Text(product.displayPrice + " per year")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                    .padding(.top, 4)
                            }
                            
                            Button("Tap to check benefits") {
                                showSubscriptionSheet = true
                            }
                            .padding(.top, 8)
                            .font(.callout)
                        }
                        .padding(.vertical, 8)
                        
                        Button("Restore Purchases") {
                            Task {
                                try? await subscriptionService.restorePurchases()
                            }
                        }
                        .font(.footnote)
                    }
                } header: {
                    Text("Subscriptions")
                        .font(.title)
                }
                
                Section {
                    Button {
                        if let url = URL(string: "https://apps.apple.com") {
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
//                            showTutorial = true
                    } label: {
                        Text("App Tutorial")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    
                    if subscriptionService.isPremium {
                        Button {
//                                showPremiumTutorial = true
                        } label: {
                            Text("Premium Tutorial")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("Tutorials")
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
//            SubscriptionSheet()
        }
//        .fullScreenCover(isPresented: $showTutorial) {
//            TutorialScreen(showActions: false)
//        }
//        .fullScreenCover(isPresented: $showPremiumTutorial) {
//            PremiumTutorialScreen(showActions: false)
//        }
    }
}
