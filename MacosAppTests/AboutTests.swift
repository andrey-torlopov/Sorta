import XCTest
import AppKit
@testable import MacosApp

@MainActor
final class AboutTests: XCTestCase {
    func testPendingLinkRejectsDuplicateOpenAndOffersRecoveryOnFailure() throws {
        let link = try XCTUnwrap(AboutConfiguration.developerLinks.first)
        let action = AboutLinkAction()
        var completion: (@MainActor (Bool) -> Void)?
        var opens = 0
        action.open(link) { _, callback in
            opens += 1
            completion = callback
        }
        action.open(link) { _, _ in opens += 1 }
        XCTAssertEqual(opens, 1)
        XCTAssertEqual(action.pendingLink, link)
        completion?(false)
        XCTAssertNil(action.pendingLink)
        XCTAssertEqual(action.failedLink, link)

        action.open(link) { _, callback in callback(true) }
        XCTAssertNil(action.failedLink)
        XCTAssertNil(action.pendingLink)
    }

    func testCopyPreservesTheExactAddressAndClearsFailure() throws {
        let links = AboutConfiguration.developerLinks
        XCTAssertEqual(Set(links.map(\.id)).count, links.count, "GUI and CLI links need distinct identities")
        for (id, address) in [
            ("gui_repository", "https://github.com/andrey-torlopov/Sorta"),
            ("repository", "https://github.com/andrey-torlopov/PhotoSorterCLI/releases")
        ] {
            let link = try XCTUnwrap(links.first(where: { $0.id == id }))
            let action = AboutLinkAction()
            action.open(link) { _, callback in callback(false) }
            var copied: String?
            action.copy(link) { copied = $0 }
            XCTAssertEqual(copied, address)
            XCTAssertNil(action.failedLink)
        }
    }

    func testWelcomeLinksUseTheSelectedLanguageAndCLIInstallationRepository() {
        XCTAssertEqual(URL(string: SortaWebLinks.help(for: .ru))?.absoluteString,
                       "https://andrey-torlopov.github.io/Sorta/help/")
        XCTAssertEqual(URL(string: SortaWebLinks.help(for: .en))?.absoluteString,
                       "https://andrey-torlopov.github.io/Sorta/en/help/")
        XCTAssertEqual(URL(string: SortaWebLinks.cliRepository)?.absoluteString,
                       "https://github.com/andrey-torlopov/PhotoSorterCLI")
        XCTAssertEqual(URL(string: SortaWebLinks.boosty)?.absoluteString,
                       "https://boosty.to/andreytorlopov")
    }

    func testAvatarIsIncludedInTheApplicationBundle() {
        XCTAssertNotNil(NSImage(named: "DeveloperAvatar"), "The developer avatar must decode from the app asset catalog")
    }
}
