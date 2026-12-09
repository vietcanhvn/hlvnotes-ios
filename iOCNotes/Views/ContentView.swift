// SPDX-FileCopyrightText: Nextcloud GmbH
// SPDX-FileCopyrightText: 2025 Iva Horn
// SPDX-License-Identifier: GPL-3.0-or-later

import NextcloudKitUI
import SwiftUI

///
/// Top level router for views based on availability of local accounts.
///
/// See ``NotesView``, ``SettingsView`` and ``ServerAddressView`` for previews in context of this.
///
struct ContentView: View {
    @Environment(Store.self) var store

    @State var selection: Int = 0

    ///
    /// Show once at launch, after which ``KeychainHelper/shouldShowOnboarding`` is set to false.
    ///
#if targetEnvironment(simulator)
    @State private var isPresentingOnboarding = false
#else
    @State private var isPresentingOnboarding = KeychainHelper.shouldShowOnboarding
#endif

    private var onboardingTitle: String {
        let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? NCBrandOptions.shared.brandName

        return String(localized: "Welcome to \(appName)", comment: "Onboarding title. The placeholder is the app name.")
    }

    private var onboardingFeatures: [OnboardingFeature] {
        [
            OnboardingFeature(
                icon: Image(systemName: "lock.shield"),
                title: String(localized: "Your Data, Your Control", comment: "Onboarding feature title."),
                description: String(localized: "Keep your data secure and under your control.", comment: "Onboarding feature description.")
            ),
            OnboardingFeature(
                icon: Image(systemName: "person.2"),
                title: String(localized: "Secure Collaboration", comment: "Onboarding feature title."),
                description: String(localized: "Work together and exchange files securely.", comment: "Onboarding feature description.")
            ),
            OnboardingFeature(
                icon: Image(systemName: "arrow.triangle.2.circlepath"),
                title: String(localized: "Always in Sync", comment: "Onboarding feature title."),
                description: String(localized: "Your notes stay up to date across all your devices.", comment: "Onboarding feature description.")
            ),
            OnboardingFeature(
                icon: Image(systemName: "wifi.slash"),
                title: String(localized: "Works Offline", comment: "Onboarding feature title."),
                description: String(localized: "Keep writing even without a connection.", comment: "Onboarding feature description.")
            )
        ]
    }

    var sharedAccounts: [SharedAccount] {
        store.sharedAccounts.compactMap {
            guard let url = URL(string: $0.url) else {
                return nil
            }

            let image: Image

            if let uiImage = $0.image {
                image = Image(uiImage: uiImage)
            } else {
                image = Image(systemName: "person.circle.fill")
            }

            return SharedAccount($0.user, on: url, with: image)
        }
    }

    var body: some View {
        if store.accounts.isEmpty && isPresentingOnboarding {
            OnboardingView(title: onboardingTitle, features: onboardingFeatures, tint: Color.accent) {
                withAnimation {
                    isPresentingOnboarding = false
                }
            }
            .onAppear {
                KeychainHelper.shouldShowOnboarding = false
            }
        } else if store.accounts.isEmpty {
            HLVLoginView(userAgent: userAgent) { host, name, password in
                store.addAccount(host: host, name: name, password: password)
            }
            .onAppear {
                // The store must update its list of shared accounts when the login user interface is about to appear.
                store.readSharedAccounts()
            }

        } else {
            TabView(selection: $selection) {
                NavigationStack {
                    NotesView()
                }
                .tabItem {
                    Label(
                        title: {
                            Text("Notes")
                        },
                        icon: {
                            Image(systemName: "note")
                        }
                    )
                }
                .tag(0)

                SettingsView()
                .tabItem {
                    Label(
                        title: {
                            Text("Settings")
                        },
                        icon: {
                            Image(systemName: "gear")
                        }
                    )
                }
                .tag(1)
            }
            .tint(Color(NCBrandColor.shared.brandColor))
#if targetEnvironment(simulator)
            .task { await runSimulatorScreenHook() }
#endif
        }
    }
}

#if targetEnvironment(simulator)
extension ContentView {
    /// Store screenshots only: HLV_SCREEN=tab:N | note:TITLE opens that screen once after launch.
    @MainActor
    func runSimulatorScreenHook() async {
        guard let spec = ProcessInfo.processInfo.environment["HLV_SCREEN"], !spec.isEmpty else { return }
        try? await Task.sleep(nanoseconds: 4_000_000_000)
        let parts = spec.split(separator: ":", maxSplits: 1).map(String.init)
        let arg = parts.count > 1 ? parts[1] : ""
        switch parts[0] {
        case "tab":
            selection = Int(arg) ?? 0
        case "note":
            if let note = Note.all()?.first(where: { $0.title == arg }) {
                _ = NotesPresenter.openEditor(for: note, isNewNote: false)
            }
        default:
            break
        }
    }
}
#endif
