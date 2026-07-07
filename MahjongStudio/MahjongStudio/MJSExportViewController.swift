//
//  MJSExportViewController.swift
//  MahjongStudio
//
//  Full-screen export preview. Shows the rendered layout on the chosen
//  background and saves a 3x high-resolution PNG to the photo library.
//

import UIKit

final class MJSExportViewController: UIViewController {

    private let project: MJSProject
    private let background = MJSGradientBackgroundView()
    private let previewContainer = MJSGlassCardView()
    private let imageView = UIImageView()
    private var renderedImage: UIImage?
    private let infoLabel = UILabel()

    init(project: MJSProject) {
        self.project = project
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Export"
        setupBackground()
        setupNav()
        setupPreview()
        setupButtons()
        renderPreview()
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

    private func setupNav() {
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .close,
                                                           target: self, action: #selector(close))
    }

    private func setupPreview() {
        previewContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(previewContainer)

        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        previewContainer.contentView.addSubview(imageView)

        infoLabel.font = MJSTheme.bodyFont(13)
        infoLabel.textColor = MJSTheme.textTertiary
        infoLabel.textAlignment = .center
        infoLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(infoLabel)

        NSLayoutConstraint.activate([
            previewContainer.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            previewContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            previewContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            previewContainer.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.6),

            imageView.topAnchor.constraint(equalTo: previewContainer.contentView.topAnchor, constant: 16),
            imageView.bottomAnchor.constraint(equalTo: previewContainer.contentView.bottomAnchor, constant: -16),
            imageView.leadingAnchor.constraint(equalTo: previewContainer.contentView.leadingAnchor, constant: 16),
            imageView.trailingAnchor.constraint(equalTo: previewContainer.contentView.trailingAnchor, constant: -16),

            infoLabel.topAnchor.constraint(equalTo: previewContainer.bottomAnchor, constant: 14),
            infoLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            infoLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
    }

    private func setupButtons() {
        let saveButton = MJSPrimaryButton(title: "Save to Photos", systemIcon: "square.and.arrow.down.fill", style: .gold)
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        saveButton.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        view.addSubview(saveButton)

        let shareButton = MJSPrimaryButton(title: "Share", systemIcon: "square.and.arrow.up", style: .glass)
        shareButton.translatesAutoresizingMaskIntoConstraints = false
        shareButton.addTarget(self, action: #selector(shareTapped), for: .touchUpInside)
        view.addSubview(shareButton)

        NSLayoutConstraint.activate([
            saveButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            saveButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            saveButton.bottomAnchor.constraint(equalTo: shareButton.topAnchor, constant: -12),

            shareButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            shareButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            shareButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }

    private func renderPreview() {
        let image = MJSExportService.shared.renderImage(tiles: project.tiles,
                                                        includeBackground: true,
                                                        scale: 3.0)
        renderedImage = image
        imageView.image = image
        if let image = image {
            let px = Int(image.size.width * image.scale)
            let py = Int(image.size.height * image.scale)
            infoLabel.text = "\(project.tiles.count) tiles · \(px) × \(py) px PNG"
        }
    }

    @objc private func close() { dismiss(animated: true) }

    @objc private func saveTapped() {
        guard let image = renderedImage else { return }
        MJSExportService.shared.saveToPhotoLibrary(image) { [weak self] result in
            switch result {
            case .success:
                self?.showAlert(title: "Saved", message: "Your layout was added to Photos.")
            case .failure(let error):
                let msg = error == .permissionDenied
                    ? "Photo access was denied. Enable it in Settings to save images."
                    : "Could not save the image. Please try again."
                self?.showAlert(title: "Export Failed", message: msg)
            }
        }
    }

    @objc private func shareTapped() {
        guard let image = renderedImage else { return }
        let vc = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        vc.popoverPresentationController?.sourceView = view
        present(vc, animated: true)
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
