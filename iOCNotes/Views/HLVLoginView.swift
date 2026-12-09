// SPDX-FileCopyrightText: 2026 HaiLua
// SPDX-License-Identifier: GPL-3.0-or-later
//
// HaiLua Notes: login locked to the HaiLua server (NCBrandOptions.loginBaseUrl).
// Same Login Flow v2 as NextcloudKitUI's ServerAddressView, without the server address field.

import AuthenticationServices
import NextcloudKit
import NextcloudKitUI
import SwiftUI

@MainActor
@Observable
final class HLVLoginModel {
    private let userAgent: String?
    private let addAccount: AddAccountHandler
    private var pollingTask: Task<Void, Never>?

    var errorMessage: String?
    var isActive = false
    var isPresentingAlert = false
    var isPresentingLoginPage = false
    var loginAddress: URL?

    init(userAgent: String?, addAccount: @escaping AddAccountHandler) {
        self.userAgent = userAgent
        self.addAccount = addAccount
    }

    func logIn() {
        guard isActive == false else { return }
        isActive = true
        let server = NCBrandOptions.shared.loginBaseUrl

        Task {
            do {
                let options = NKRequestOptions(customUserAgent: userAgent)
                let (_, status) = await NextcloudKit.shared.getServerStatusAsync(serverUrl: server, options: options)
                if case .failure(let error) = status { throw error }
                let (endpoint, login, token) = try await NextcloudKit.shared.getLoginFlowV2(serverUrl: server, options: options)
                startPolling(token: token, endpoint: endpoint)
                loginAddress = login
#if targetEnvironment(simulator)
                // Store screenshots: the login page is opened in a desktop browser instead.
                let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                try? login.absoluteString.write(to: docs.appendingPathComponent("hlv_login_url.txt"), atomically: true, encoding: .utf8)
#else
                isPresentingLoginPage = true
#endif
            } catch {
                endLogin(error)
            }
        }
    }

    private func startPolling(token: String, endpoint: URL) {
        pollingTask?.cancel()
        pollingTask = Task { [weak self] in
            guard let self else { return }
            let options = NKRequestOptions(customUserAgent: self.userAgent)
            while Task.isCancelled == false {
                let poll = await NextcloudKit.shared.getLoginFlowV2PollAsync(token: token, endpoint: endpoint.absoluteString, options: options)
                if poll.error == .success, let server = poll.server, let host = URL(string: server),
                   let name = poll.loginName, let password = poll.appPassword {
                    self.pollingTask = nil
                    self.isActive = false
                    self.isPresentingLoginPage = false
                    self.addAccount(host, name, password)
                    return
                }
                if poll.error != .success, poll.responseData?.response?.statusCode != 404 {
                    self.endLogin(poll.error)
                    return
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    func presentLoginPage(_ url: URL, using session: WebAuthenticationSession) async {
        do {
            _ = try await session.authenticate(using: url, callbackURLScheme: "nc", preferredBrowserSession: .ephemeral)
        } catch {
            guard isPresentingLoginPage else { return }
            if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin {
                cancel()
            } else {
                endLogin(error)
            }
        }
    }

    func cancel() {
        pollingTask?.cancel()
        pollingTask = nil
        isActive = false
        isPresentingLoginPage = false
    }

    private func endLogin(_ error: Error?) {
        cancel()
        if let error {
            errorMessage = (error as? NKError)?.errorDescription ?? error.localizedDescription
            isPresentingAlert = true
        }
    }
}

struct HLVLoginView: View {
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession
    @State private var model: HLVLoginModel

    init(userAgent: String?, addAccount: @escaping AddAccountHandler) {
        _model = State(initialValue: HLVLoginModel(userAgent: userAgent, addAccount: addAccount))
    }

    private var serverHost: String {
        URL(string: NCBrandOptions.shared.loginBaseUrl)?.host() ?? NCBrandOptions.shared.loginBaseUrl
    }

    var body: some View {
        @Bindable var model = model

        VStack(spacing: 24) {
            Spacer()
            Image("BrandLogo")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: 220, maxHeight: 220)
            Text(NCBrandOptions.shared.brandName)
                .font(.largeTitle.bold())
                .foregroundStyle(Color.accent)
            Spacer()
            Button {
                model.logIn()
            } label: {
                HStack {
                    if model.isActive {
                        ProgressView().tint(.white)
                    }
                    Text("Log in")
                        .font(.headline)
                }
                .frame(maxWidth: 360)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.accent)
            .controlSize(.large)
            .disabled(model.isActive)
            Text(serverHost)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Spacer().frame(height: 40)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
#if targetEnvironment(simulator)
        .task { model.logIn() }
#endif
        .task(id: model.isPresentingLoginPage) {
            guard model.isPresentingLoginPage, let url = model.loginAddress else { return }
            await model.presentLoginPage(url, using: webAuthenticationSession)
        }
        .alert("Login Failed", isPresented: $model.isPresentingAlert) {
            Button("OK") { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "?")
        }
    }
}
