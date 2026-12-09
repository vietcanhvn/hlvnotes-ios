// SPDX-FileCopyrightText: Nextcloud GmbH
// SPDX-FileCopyrightText: 2017 Marino Faggiana
// SPDX-License-Identifier: GPL-3.0-or-later

import UIKit

let userAgent: String = {
    let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
    // Original Nextcloud useragent "Mozilla/5.0 (iOS) Nextcloud-iOS/\(appVersion)"
    return "Mozilla/5.0 (iOS) \(appName ?? "")/\(appVersion ?? "")"
}()

class NCBrandOptions: NSObject {
    static let shared: NCBrandOptions = {
        let instance = NCBrandOptions()
        return instance
    }()

    private override init() {}

    var brandName: String = "HaiLua Notes"
    var textCopyrightNextcloudiOS: String = "Nextcloud Hydrogen for iOS %@ © 2024"
    var textCopyrightNextcloudServer: String = "Nextcloud Server %@"
    var loginBaseUrl: String = "https://nex.xemthem.link"

    var privacyUrl: String = "https://nex.xemthem.link/hlvnotes/privacy"
    var sourceCodeUrl: String = "https://github.com/vietcanhvn/hlvnotes-ios"

    var capabilitiesGroup: String = "group.vip.hailua.notes"
    var capabilitiesGroupApps: String = "group.vip.hailua.notes"

    var disableCustomLoginUrl: Bool = true
    var disableMultiAccount: Bool = true
}

class NCBrandColor: NSObject {
    static let shared: NCBrandColor = {
        let instance = NCBrandColor()
        return instance
    }()

    let brandColor: UIColor = UIColor(red: 32.0 / 255.0, green: 113.0 / 255.0, blue: 132.0 / 255.0, alpha: 1.0)
    var brandTextColor: UIColor = .white
}
