//
//  MJSTileDetailViewController.swift
//  MahjongStudio
//
//  A full-screen close-up of one tile, presented from the gallery. The whole
//  point is to sell realism: a large vector-rendered tile that physically
//  tilts in 3D under your finger, with a moving specular highlight and a
//  shadow that shifts to match. Drag to rotate, release to spring back.
//
//  Everything is drawn in code (MJSTileRenderer) — no asset images, offline.
//

import UIKit

final class MJSTileDetailViewController: UIViewController {

    private let type: MJSTileType

    private let background = MJSGradientBackgroundView()
    private let tileContainer = UIView()       // holds perspective transform
    private let tileImageView = UIImageView()
    private let glare = CAGradientLayer()       // specular highlight that tracks tilt
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let hintLabel = UILabel()

    private var currentTilt = CGPoint.zero      // -1...1 on each axis

    init(type: MJSTileType) {
        self.type = type
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupBackground()
        setupCloseButton()
        setupTile()
        setupLabels()
        setupGestures()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        background.startAnimating()
        animateIn()
        startIdleFloat()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: - Setup

    private func setupBackground() {
        background.frame = view.bounds
        background.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(background)

        // Tap outside the tile dismisses.
        let dismissTap = UITapGestureRecognizer(target: self, action: #selector(close))
        background.addGestureRecognizer(dismissTap)
        background.isUserInteractionEnabled = true
    }

    private func setupCloseButton() {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 30)
        button.setImage(UIImage(systemName: "xmark.circle.fill", withConfiguration: config), for: .normal)
        button.tintColor = MJSTheme.textSecondary
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(close), for: .touchUpInside)
        view.addSubview(button)
        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            button.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])
    }

    private func setupTile() {
        tileContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tileContainer)

        // Big crisp render — 3x the standard node width for a poster look.
        let width: CGFloat = 200
        tileImageView.image = MJSTileImageCache.shared.image(for: type, width: width * UIScreen.main.scale)
        tileImageView.contentMode = .scaleAspectFit
        tileImageView.translatesAutoresizingMaskIntoConstraints = false
        tileImageView.layer.shadowColor = UIColor.black.cgColor
        tileImageView.layer.shadowOpacity = 0.55
        tileImageView.layer.shadowRadius = 28
        tileImageView.layer.shadowOffset = CGSize(width: 0, height: 22)
        tileContainer.addSubview(tileImageView)

        // Specular glare overlay, clipped to the tile's rounded face.
        glare.colors = [
            UIColor.white.withAlphaComponent(0.0).cgColor,
            UIColor.white.withAlphaComponent(0.45).cgColor,
            UIColor.white.withAlphaComponent(0.0).cgColor,
        ]
        glare.locations = [0.0, 0.5, 1.0]
        glare.startPoint = CGPoint(x: 0, y: 0)
        glare.endPoint = CGPoint(x: 1, y: 1)
        tileImageView.layer.addSublayer(glare)

        let h = width * MJSTileImageCache.aspect
        NSLayoutConstraint.activate([
            tileContainer.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            tileContainer.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -30),
            tileImageView.widthAnchor.constraint(equalToConstant: width),
            tileImageView.heightAnchor.constraint(equalToConstant: h),
            tileImageView.centerXAnchor.constraint(equalTo: tileContainer.centerXAnchor),
            tileImageView.centerYAnchor.constraint(equalTo: tileContainer.centerYAnchor),
            tileContainer.widthAnchor.constraint(equalToConstant: width),
            tileContainer.heightAnchor.constraint(equalToConstant: h),
        ])

        // Establish the 3D perspective on the container.
        var perspective = CATransform3DIdentity
        perspective.m34 = -1.0 / 700.0
        tileContainer.layer.sublayerTransform = perspective
    }

    private func setupLabels() {
        titleLabel.text = displayName(for: type)
        titleLabel.font = MJSTheme.displayFont(26)
        titleLabel.textColor = MJSTheme.textPrimary
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel)

        subtitleLabel.text = suitName(for: type.suit)
        subtitleLabel.font = MJSTheme.bodyFont(15)
        subtitleLabel.textColor = MJSTheme.jade
        subtitleLabel.textAlignment = .center
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(subtitleLabel)

        hintLabel.text = "Drag the tile to feel the 3D tilt"
        hintLabel.font = MJSTheme.bodyFont(13)
        hintLabel.textColor = MJSTheme.textTertiary
        hintLabel.textAlignment = .center
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hintLabel)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: tileContainer.bottomAnchor, constant: 44),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 6),
            subtitleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            hintLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -30),
            hintLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
        ])
    }

    private func setupGestures() {
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        tileContainer.addGestureRecognizer(pan)
        tileContainer.isUserInteractionEnabled = true
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        glare.frame = tileImageView.bounds
        // Match the tile face corner radius so the glare doesn't spill out.
        let scale = tileImageView.bounds.width / MJSTileRenderer.nodeSize.width
        glare.cornerRadius = MJSTileMetrics.cornerRadius * scale
        glare.masksToBounds = true
    }

    // MARK: - Tilt interaction

    @objc private func handlePan(_ g: UIPanGestureRecognizer) {
        let translation = g.translation(in: view)
        switch g.state {
        case .began:
            stopIdleFloat()
            fallthrough
        case .changed:
            // Map drag distance to a tilt in -1...1 (clamped).
            let tx = max(-1, min(1, translation.x / 120))
            let ty = max(-1, min(1, translation.y / 120))
            currentTilt = CGPoint(x: tx, y: ty)
            applyTilt(currentTilt, animated: false)
        case .ended, .cancelled, .failed:
            springBack()
        default: break
        }
    }

    private func applyTilt(_ tilt: CGPoint, animated: Bool) {
        let maxAngle: CGFloat = .pi / 7   // ~25°
        let rotateY = tilt.x * maxAngle
        let rotateX = -tilt.y * maxAngle

        let apply = {
            var t = CATransform3DIdentity
            t = CATransform3DRotate(t, rotateX, 1, 0, 0)
            t = CATransform3DRotate(t, rotateY, 0, 1, 0)
            self.tileImageView.layer.transform = t

            // Shadow shifts opposite the tilt for grounded realism.
            self.tileImageView.layer.shadowOffset =
                CGSize(width: -tilt.x * 26, height: 22 - tilt.y * 14)
            // Glare sweeps across following the tilt direction.
            let gx = 0.5 + tilt.x * 0.5
            let gy = 0.5 + tilt.y * 0.5
            self.glare.startPoint = CGPoint(x: gx - 0.5, y: gy - 0.5)
            self.glare.endPoint = CGPoint(x: gx + 0.5, y: gy + 0.5)
        }

        if animated {
            UIView.animate(withDuration: 0.5, delay: 0,
                           usingSpringWithDamping: 0.55, initialSpringVelocity: 0.4,
                           options: [.allowUserInteraction]) {
                CATransaction.begin()
                CATransaction.setDisableActions(false)
                apply()
                CATransaction.commit()
            }
        } else {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            apply()
            CATransaction.commit()
        }
    }

    private func springBack() {
        currentTilt = .zero
        applyTilt(.zero, animated: true)
        // Resume the gentle idle float after settling.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.startIdleFloat()
        }
    }

    // MARK: - Idle float (subtle life when untouched)

    private func startIdleFloat() {
        let anim = CABasicAnimation(keyPath: "transform.rotation.y")
        anim.fromValue = -0.06
        anim.toValue = 0.06
        anim.duration = 3.0
        anim.autoreverses = true
        anim.repeatCount = .infinity
        anim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        tileImageView.layer.add(anim, forKey: "idleFloat")
    }

    private func stopIdleFloat() {
        tileImageView.layer.removeAnimation(forKey: "idleFloat")
    }

    // MARK: - Present / dismiss

    private func animateIn() {
        tileContainer.transform = CGAffineTransform(scaleX: 0.6, y: 0.6)
        tileContainer.alpha = 0
        UIView.animate(withDuration: 0.42, delay: 0,
                       usingSpringWithDamping: 0.7, initialSpringVelocity: 0.6,
                       options: []) {
            self.tileContainer.transform = .identity
            self.tileContainer.alpha = 1
        }
    }

    @objc private func close() {
        dismiss(animated: true)
    }

    // MARK: - Naming

    private func displayName(for type: MJSTileType) -> String {
        switch type.suit {
        case .characters: return "\(type.rank ?? 0) Characters"
        case .bamboo:     return "\(type.rank ?? 0) Bamboo"
        case .dots:       return "\(type.rank ?? 0) Dots"
        case .wind:
            switch type {
            case .windEast:  return "East Wind"
            case .windSouth: return "South Wind"
            case .windWest:  return "West Wind"
            case .windNorth: return "North Wind"
            default: return ""
            }
        case .dragon:
            switch type {
            case .dragonRed:   return "Red Dragon"
            case .dragonGreen: return "Green Dragon"
            case .dragonWhite: return "White Dragon"
            default: return ""
            }
        }
    }

    private func suitName(for suit: MJSSuit) -> String {
        switch suit {
        case .characters: return "Characters"
        case .bamboo:     return "Bamboo"
        case .dots:       return "Dots"
        case .wind:       return "Winds"
        case .dragon:     return "Dragons"
        }
    }
}
