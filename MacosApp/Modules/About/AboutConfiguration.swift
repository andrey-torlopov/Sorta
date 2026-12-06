import Foundation

enum SortaWebLinks {
    static let boosty = "https://boosty.to/andreytorlopov"
    static let cliRepository = "https://github.com/andrey-torlopov/PhotoSorterCLI"

    static func help(for language: AppLanguage) -> String {
        switch language {
        case .ru: "https://andrey-torlopov.github.io/Sorta/help/"
        case .en: "https://andrey-torlopov.github.io/Sorta/en/help/"
        }
    }
}

struct AboutConfiguration {
    let version: String?
    let build: String?
    let links: [AboutExternalLink]

    static let developerLinks: [AboutExternalLink] = [
        AboutExternalLink(id: "boosty", titleKey: "about_boosty", symbol: "heart",
                          address: SortaWebLinks.boosty, displayAddress: "boosty.to/andreytorlopov"),
        AboutExternalLink(id: "gui_repository", titleKey: "about_gui_repository", symbol: "macwindow",
                          address: "https://github.com/andrey-torlopov/Sorta", displayAddress: "andrey-torlopov / Sorta"),
        AboutExternalLink(id: "repository", titleKey: "about_cli_repository", symbol: "terminal",
                          address: SortaWebLinks.cliRepository + "/releases", displayAddress: "andrey-torlopov / PhotoSorterCLI", descriptionKey: "about_cli_description"),
        AboutExternalLink(id: "support", titleKey: "about_support", symbol: "envelope",
                          address: "mailto:mail@torlopov.dev", displayAddress: "mail@torlopov.dev")
    ]
}

