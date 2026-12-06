import SwiftUI

/// Корень NavigationStack. Единственный экран с Metal-анимацией.
/// Пользователь выбирает ОДНУ исходную папку (source); по выбору поток уходит на ActionSelection.
struct WelcomeView: View {
    let onOpenSettings: () -> Void
    @Environment(\.appLocalizer) private var localizer
    @Environment(AppCoordinator.self) private var coordinator

    var body: some View {
        ZStack {
            WelcomeBackground()

            VStack(spacing: DesignSystem.Spacing.xl) {
                Spacer()

                VStack(spacing: DesignSystem.Spacing.m) {
                    Text(localizer("welcome_title"))
                        .font(DesignSystem.Typography.screenTitle)
                        .foregroundColor(Colors.textPrimary)
                    Text(localizer("welcome_subtitle"))
                        .font(DesignSystem.Typography.bodyEmphasis)
                        .foregroundColor(Colors.textSecondary)
                        .multilineTextAlignment(.center)
                }

                GlassCard {
                    FolderDropZone(
                        title: localizer("source_folder_button"),
                        pathText: coordinator.sourcePath(using: localizer)
                    ) { url in
                        Task { await coordinator.selectSource(url) }
                    }
                }
                .frame(maxWidth: 520)

                Spacer()
                Button(action: onOpenSettings) {
                    Label(localizer("settings_title"), systemImage: "gearshape")
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("open-settings")
                .padding(.bottom, 24)
            }
            .padding(.horizontal, DesignSystem.Spacing.screenEdge)
        }
        .safeAreaInset(edge: .top, alignment: .leading) {
            WelcomeShortcuts()
                .padding(.leading, DesignSystem.Spacing.l)
                .padding(.top, DesignSystem.Spacing.s)
        }
    }
}

private struct WelcomeShortcuts: View {
    @Environment(\.appLocalizer) private var localizer
    @State private var showsCLI = false

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.s) {
            if let url = URL(string: SortaWebLinks.boosty) {
                Link(destination: url) {
                    Label(localizer("welcome_support_developer"), systemImage: "cup.and.saucer")
                }
                .labelStyle(.iconOnly)
                .help(localizer("welcome_support_developer"))
                .accessibilityIdentifier("welcome-boosty")
            }

            if let url = URL(string: SortaWebLinks.help(for: localizer.language)) {
                Link(destination: url) {
                    Label(localizer("help_menu_title"), systemImage: "questionmark.circle")
                }
                .labelStyle(.iconOnly)
                .help(localizer("help_menu_title"))
                .accessibilityIdentifier("welcome-help")
            }

            Button { showsCLI = true } label: {
                Label {
                    Text(verbatim: "CLI")
                } icon: {
                    Image(systemName: "terminal")
                }
            }
            .help(localizer("about_cli_repository"))
            .accessibilityLabel(localizer("about_cli_repository"))
            .accessibilityIdentifier("welcome-cli")
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .sheet(isPresented: $showsCLI) {
            CLIInformationView()
        }
    }
}

private struct CLIInformationView: View {
    @Environment(\.appLocalizer) private var localizer
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.l) {
            Label {
                Text(verbatim: "PhotoSorterCLI")
            } icon: {
                Image(systemName: "terminal")
            }
            .font(DesignSystem.Typography.sectionHeader)

            Text(localizer("welcome_cli_description"))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("cli-description")

            HStack {
                if let url = URL(string: SortaWebLinks.cliRepository) {
                    Link(destination: url) {
                        Label(localizer("welcome_cli_install"), systemImage: "arrow.up.right.square")
                    }
                    .accessibilityIdentifier("cli-repository")
                }
                Spacer()
                Button(localizer("close_button")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("cli-close")
            }
        }
        .padding(DesignSystem.Spacing.xxl)
        .frame(width: 440)
    }
}

/// Управляет жизненным циклом Metal-рендера: пауза, когда welcome не виден ИЛИ окно неактивно.
/// При отсутствии Metal - статичный тёмный фон Pro Dark Glass.
struct WelcomeBackground: View {
    @Environment(\.appLocalizer) private var localizer
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @State private var isVisible = false

    var body: some View {
        Group {
            if GlowMetalView.isMetalAvailable {
                GlowMetalView(
                    isPaused: !isVisible || scenePhase != .active,
                    isLight: colorScheme == .light
                )
                .overlay(Colors.base.opacity(0.35)) // подложка под контраст текста (адаптивна к теме)
            } else {
                DesignSystem.screenBackground
            }
        }
        .ignoresSafeArea()
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
    }
}
