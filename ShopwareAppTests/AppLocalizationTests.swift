import XCTest
@testable import ShopwareApp

final class AppLocalizationTests: XCTestCase {
    func testRuntimeStringsFollowTheLanguageSelectedInsideTheApp() {
        let defaults = UserDefaults.standard
        let previousLanguage = defaults.object(forKey: "appLanguage")
        defer {
            if let previousLanguage {
                defaults.set(previousLanguage, forKey: "appLanguage")
            } else {
                defaults.removeObject(forKey: "appLanguage")
            }
        }

        defaults.set("en", forKey: "appLanguage")
        XCTAssertEqual(AppLocalization.string("Save API key"), "Save API key")

        defaults.set("es", forKey: "appLanguage")
        XCTAssertEqual(AppLocalization.string("Save API key"), "Guardar clave API")

        defaults.set("de", forKey: "appLanguage")
        XCTAssertEqual(AppLocalization.string("Save API key"), "API-Schlüssel speichern")
    }
}

/// Guards the translation files themselves: every language must contain every
/// key, with the same format placeholders, so no screen falls back to English.
final class LocalizationCompletenessTests: XCTestCase {
    private func table(_ language: String) throws -> [String: String] {
        let url = try XCTUnwrap(
            Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: language),
            "Missing Localizable.strings for \(language)"
        )
        return try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String])
    }

    private func placeholders(_ text: String) -> [String] {
        let pattern = #"%(?:\d+\$)?[-+ 0#]*\d*(?:\.\d+)?(?:ll|l|h)?[@dDuUxXoOfeEgGcCsSpaA%]"#
        let regex = try! NSRegularExpression(pattern: pattern)
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range)
            .compactMap { Range($0.range, in: text).map { String(text[$0]) } }
            .sorted()
    }

    func testEveryLanguageHasTheSameKeys() throws {
        let english = try table("en")
        XCTAssertFalse(english.isEmpty)
        for language in ["de", "es"] {
            let other = try table(language)
            let missing = Set(english.keys).subtracting(other.keys).sorted()
            let extra = Set(other.keys).subtracting(english.keys).sorted()
            XCTAssertTrue(missing.isEmpty, "\(language) is missing: \(missing)")
            XCTAssertTrue(extra.isEmpty, "\(language) has keys English lacks: \(extra)")
        }
    }

    func testTranslationsKeepTheirPlaceholders() throws {
        for language in ["en", "de", "es"] {
            for (key, value) in try table(language) {
                XCTAssertFalse(value.isEmpty, "\(language): empty value for \(key)")
                XCTAssertEqual(placeholders(key), placeholders(value), "\(language): placeholders differ for \(key)")
            }
        }
    }

    func testPermissionPromptsExistInEveryLanguage() throws {
        func plist(_ language: String) throws -> [String: String] {
            let url = try XCTUnwrap(
                Bundle.main.url(forResource: "InfoPlist", withExtension: "strings", subdirectory: nil, localization: language),
                "Missing InfoPlist.strings for \(language)"
            )
            return try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String])
        }
        let english = try plist("en")
        XCTAssertNotNil(english["NSLocalNetworkUsageDescription"])
        for language in ["de", "es"] {
            let other = try plist(language)
            XCTAssertEqual(Set(other.keys), Set(english.keys), "\(language) permission prompts differ")
            for (key, value) in other {
                XCTAssertNotEqual(value, english[key], "\(language): \(key) is still English")
            }
        }
    }

    func testChoosingALanguageAlsoSetsTheSystemLanguageForTheApp() {
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: "AppleLanguages")
        defer {
            if let previous { defaults.set(previous, forKey: "AppleLanguages") }
            else { defaults.removeObject(forKey: "AppleLanguages") }
        }
        AppLanguage.applyToSystem("de")
        XCTAssertEqual(defaults.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")?["AppleLanguages"] as? [String]
                       ?? defaults.stringArray(forKey: "AppleLanguages"), ["de"])
        AppLanguage.applyToSystem("system")
        XCTAssertNil(defaults.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")?["AppleLanguages"])
    }

    func testRuntimeMessagesResolveInEveryLanguage() {
        let defaults = UserDefaults.standard
        let previousLanguage = defaults.object(forKey: "appLanguage")
        defer {
            if let previousLanguage {
                defaults.set(previousLanguage, forKey: "appLanguage")
            } else {
                defaults.removeObject(forKey: "appLanguage")
            }
        }

        defaults.set("de", forKey: "appLanguage")
        XCTAssertEqual(AppLocalization.string("Not connected."), "Kein Shop verbunden.")
        XCTAssertEqual(AppLocalization.string("Shopware request failed with status \(500)."),
                       "Die Shopware-Anfrage ist mit Status 500 fehlgeschlagen.")
        XCTAssertEqual(AppLocalization.string("MANAGE"), "VERWALTEN")

        defaults.set("es", forKey: "appLanguage")
        XCTAssertEqual(AppLocalization.string("Not connected."), "No hay ninguna tienda conectada.")
        XCTAssertEqual(AppLocalization.string("\(3) shop changes"), "3 cambios en la tienda")
        XCTAssertEqual(AppLocalization.string("Pending"), "Pendiente")
    }
}

@MainActor
final class PriceInputTests: XCTestCase {
    func testParsesPricesInAnyCommonNotation() {
        XCTAssertEqual(ProductEditView.parsePrice("10.99"), Decimal(string: "10.99"))
        XCTAssertEqual(ProductEditView.parsePrice("10,99"), Decimal(string: "10.99"))
        XCTAssertEqual(ProductEditView.parsePrice("1.234,50"), Decimal(string: "1234.50"))
        XCTAssertEqual(ProductEditView.parsePrice("1,234.50"), Decimal(string: "1234.50"))
        XCTAssertEqual(ProductEditView.parsePrice(" 7 "), Decimal(7))
        XCTAssertNil(ProductEditView.parsePrice(""))
        XCTAssertNil(ProductEditView.parsePrice("1.2.3"))
    }

    func testPriceUsesTheAppLanguageDecimalSeparator() {
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: "appLanguage")
        defer {
            if let previous { defaults.set(previous, forKey: "appLanguage") } else { defaults.removeObject(forKey: "appLanguage") }
        }
        defaults.set("de", forKey: "appLanguage")
        XCTAssertEqual(ProductEditView.priceString(Decimal(string: "1234.5")!), "1234,50")
        defaults.set("en", forKey: "appLanguage")
        XCTAssertEqual(ProductEditView.priceString(Decimal(string: "1234.5")!), "1234.50")
    }
}
