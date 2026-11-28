//
//  AppSettings.swift
//  ShopwareApp
//
//  User-selectable app language and appearance, persisted via @AppStorage.
//

import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    static let storageKey = "appLanguage"

    case system
    case english = "en"
    case spanish = "es"
    case german = "de"

    var id: String { rawValue }

    var locale: Locale {
        switch self {
        case .system: return .autoupdatingCurrent
        case .english: return Locale(identifier: "en")
        case .spanish: return Locale(identifier: "es")
        case .german: return Locale(identifier: "de")
        }
    }

    /// Also tells iOS which language this app uses, so text drawn by the system
    /// (photo picker, copy/paste menus, permission prompts, keyboard) matches
    /// the app. iOS reads this at launch, so it takes effect after a restart.
    /// "System language" removes the override and follows the iPhone again.
    static func applyToSystem(_ code: String) {
        let defaults = UserDefaults.standard
        if let language = AppLanguage(rawValue: code), language != .system {
            defaults.set([language.rawValue], forKey: "AppleLanguages")
        } else {
            defaults.removeObject(forKey: "AppleLanguages")
        }
    }

    /// Re-applies a language chosen inside the app at launch. "System" is left
    /// alone so a language picked in the iOS Settings app is not overwritten.
    static func syncSystemLanguageAtLaunch() {
        let code = UserDefaults.standard.string(forKey: storageKey) ?? AppLanguage.system.rawValue
        guard code != AppLanguage.system.rawValue else { return }
        applyToSystem(code)
    }

    var title: LocalizedStringKey {
        switch self {
        case .system: return "System language"
        case .english: return "English"
        case .spanish: return "Spanish"
        case .german: return "German"
        }
    }
}

enum AppAppearance: String, CaseIterable, Identifiable {
    static let storageKey = "appAppearance"

    case system
    case light
    case dark

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}
