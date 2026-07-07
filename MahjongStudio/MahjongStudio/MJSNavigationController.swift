//
//  MJSNavigationController.swift
//  MahjongStudio
//
//  Applies the dark, translucent navigation styling globally so no screen
//  falls back to the default white system chrome.
//

import UIKit

final class MJSNavigationController: UINavigationController {

    override func viewDidLoad() {
        super.viewDidLoad()

        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        appearance.backgroundColor = MJSTheme.backgroundTop.withAlphaComponent(0.3)
        appearance.titleTextAttributes = [
            .foregroundColor: MJSTheme.textPrimary,
            .font: MJSTheme.titleFont(18)
        ]
        appearance.largeTitleTextAttributes = [
            .foregroundColor: MJSTheme.textPrimary,
            .font: MJSTheme.displayFont(32)
        ]

        navigationBar.standardAppearance = appearance
        navigationBar.scrollEdgeAppearance = appearance
        navigationBar.compactAppearance = appearance
        navigationBar.tintColor = MJSTheme.jade
        navigationBar.isTranslucent = true
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
}
