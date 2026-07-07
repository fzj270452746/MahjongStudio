//
//  MJSSettingsViewController.swift
//  MahjongStudio
//
//  Custom-designed settings — glass rows with gradient toggles over the
//  animated backdrop, deliberately avoiding the default grouped-table look.
//

import UIKit

final class MJSSettingsViewController: UIViewController {

    private let background = MJSGradientBackgroundView()
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let settings = MJSSettingsService.shared

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Settings"
        setupBackground()
        setupScroll()
        buildRows()
        buildAbout()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        background.startAnimating()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    private func setupBackground() {
        background.frame = view.bounds
        background.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(background)
    }

    private func setupScroll() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        view.addSubview(scrollView)

        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            stack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -20),
            stack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -40),
            stack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -40),
        ])
    }

    private func buildRows() {
        stack.addArrangedSubview(sectionHeader("CANVAS DEFAULTS"))
        stack.addArrangedSubview(toggleRow(title: "Show Grid",
                                           subtitle: "Display the alignment grid on new layouts",
                                           isOn: settings.gridEnabled) { self.settings.gridEnabled = $0 })
        stack.addArrangedSubview(toggleRow(title: "Snap to Grid & Tiles",
                                           subtitle: "Auto-align tiles while dragging",
                                           isOn: settings.snapEnabled) { self.settings.snapEnabled = $0 })
        stack.addArrangedSubview(toggleRow(title: "Alignment Guides",
                                           subtitle: "Show guide lines when edges align",
                                           isOn: settings.guidesEnabled) { self.settings.guidesEnabled = $0 })

        stack.addArrangedSubview(sectionHeader("EDITING"))
        stack.addArrangedSubview(toggleRow(title: "Haptic Feedback",
                                           subtitle: "Subtle taps on selection and placement",
                                           isOn: settings.hapticsEnabled) { self.settings.hapticsEnabled = $0 })
        stack.addArrangedSubview(toggleRow(title: "Auto-Save",
                                           subtitle: "Persist changes automatically",
                                           isOn: settings.autosaveEnabled) { self.settings.autosaveEnabled = $0 })
    }

    private func buildAbout() {
        stack.addArrangedSubview(sectionHeader("ABOUT"))
        let card = MJSGlassCardView()
        card.cornerRadius = MJSTheme.cornerMedium
        card.translatesAutoresizingMaskIntoConstraints = false

        let label = UILabel()
        label.numberOfLines = 0
        label.font = MJSTheme.bodyFont(13)
        label.textColor = MJSTheme.textSecondary
        label.text = "Mahjong Studio\nA fully offline mahjong layout designer.\nVersion 1.0"
        label.translatesAutoresizingMaskIntoConstraints = false
        card.contentView.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: card.contentView.topAnchor, constant: 16),
            label.bottomAnchor.constraint(equalTo: card.contentView.bottomAnchor, constant: -16),
            label.leadingAnchor.constraint(equalTo: card.contentView.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: card.contentView.trailingAnchor, constant: -16),
        ])
        stack.addArrangedSubview(card)
    }

    // MARK: - Builders

    private func sectionHeader(_ text: String) -> UIView {
        let label = UILabel()
        label.text = text
        label.font = MJSTheme.titleFont(12)
        label.textColor = MJSTheme.jade
        let container = UIView()
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -2),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 4),
        ])
        return container
    }

    private func toggleRow(title: String, subtitle: String, isOn: Bool,
                           onChange: @escaping (Bool) -> Void) -> UIView {
        let card = MJSGlassCardView()
        card.cornerRadius = MJSTheme.cornerMedium
        card.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = MJSTheme.titleFont(16)
        titleLabel.textColor = MJSTheme.textPrimary
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        let subtitleLabel = UILabel()
        subtitleLabel.text = subtitle
        subtitleLabel.font = MJSTheme.bodyFont(12)
        subtitleLabel.textColor = MJSTheme.textTertiary
        subtitleLabel.numberOfLines = 0
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        let toggle = UISwitch()
        toggle.isOn = isOn
        toggle.onTintColor = MJSTheme.jade
        toggle.translatesAutoresizingMaskIntoConstraints = false
        let action = UIAction { _ in onChange(toggle.isOn) }
        toggle.addAction(action, for: .valueChanged)

        let inner = card.contentView
        inner.addSubview(titleLabel)
        inner.addSubview(subtitleLabel)
        inner.addSubview(toggle)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: inner.topAnchor, constant: 14),
            titleLabel.leadingAnchor.constraint(equalTo: inner.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: toggle.leadingAnchor, constant: -12),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 3),
            subtitleLabel.leadingAnchor.constraint(equalTo: inner.leadingAnchor, constant: 16),
            subtitleLabel.trailingAnchor.constraint(equalTo: toggle.leadingAnchor, constant: -12),
            subtitleLabel.bottomAnchor.constraint(equalTo: inner.bottomAnchor, constant: -14),

            toggle.centerYAnchor.constraint(equalTo: inner.centerYAnchor),
            toggle.trailingAnchor.constraint(equalTo: inner.trailingAnchor, constant: -16),
        ])
        return card
    }
}
