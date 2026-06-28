//
//  BookAnchorManager.swift
//  Durect Aligner Book
//
//  Drives ARKit image tracking: detects the book cover in the user's
//  surroundings and anchors a 3D model onto it.
//

import ARKit
import RealityKit
import SwiftUI
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// Recognises the printed book cover and places a USDZ model on top of it.
@MainActor
@Observable
final class BookAnchorManager {

    /// Root entity added to the RealityView. All anchored models hang off this.
    let rootEntity = Entity()

    /// Human-readable status, surfaced in the UI for debugging / feedback.
    private(set) var statusMessage = "Avvia lo spazio immersivo e inquadra la copertina del libro."

    // MARK: - Configuration

    /// File name (without extension) of the reference photo bundled in the app.
    private let referenceImageName = "BookCover"
    /// File name (without extension) of the USDZ model bundled in the app.
    private let modelName = "BookModel"

    /// Real-world width of the printed book cover, in meters.
    /// Measure your physical book and update this for accurate placement.
    private let bookCoverPhysicalWidth: CGFloat = 0.15

    // MARK: - Private state

    private let session = ARKitSession()
    private var imageTracking: ImageTrackingProvider?
    private var anchoredEntities: [UUID: Entity] = [:]

    // MARK: - Session lifecycle

    /// Starts the ARKit session and continuously consumes image-tracking updates.
    func runSession() async {
        guard ImageTrackingProvider.isSupported else {
            statusMessage = "Il tracciamento delle immagini non è supportato su questo dispositivo."
            return
        }

        guard let referenceImage = loadReferenceImage() else {
            statusMessage = "Impossibile caricare l'immagine di riferimento \"\(referenceImageName).jpg\"."
            return
        }

        let provider = ImageTrackingProvider(referenceImages: [referenceImage])
        imageTracking = provider

        // Ask for the world-sensing permission that image tracking requires.
        let authorizations = await session.requestAuthorization(for: [.worldSensing])
        guard authorizations[.worldSensing] == .allowed else {
            statusMessage = "Permesso di rilevamento ambientale non concesso."
            return
        }

        do {
            try await session.run([provider])
        } catch {
            statusMessage = "Avvio della sessione ARKit non riuscito: \(error.localizedDescription)"
            return
        }

        statusMessage = "In attesa di riconoscere la copertina del libro…"

        for await update in provider.anchorUpdates {
            await process(update)
        }
    }

    /// Stops tracking and clears any placed models.
    func stopSession() {
        session.stop()
        for entity in anchoredEntities.values {
            entity.removeFromParent()
        }
        anchoredEntities.removeAll()
    }

    // MARK: - Anchor updates

    private func process(_ update: AnchorUpdate<ImageAnchor>) async {
        let anchor = update.anchor

        switch update.event {
        case .added:
            // Holder is positioned at the detected image; the model is its child
            // so you can tweak offset/scale without fighting the anchor transform.
            let holder = Entity()
            holder.transform = Transform(matrix: anchor.originFromAnchorTransform)
            holder.isEnabled = anchor.isTracked

            if let model = await loadModel() {
                holder.addChild(model)
            }

            rootEntity.addChild(holder)
            anchoredEntities[anchor.id] = holder
            statusMessage = "Libro riconosciuto: modello 3D mostrato."

        case .updated:
            guard let holder = anchoredEntities[anchor.id] else { return }
            holder.transform = Transform(matrix: anchor.originFromAnchorTransform)
            holder.isEnabled = anchor.isTracked

        case .removed:
            anchoredEntities[anchor.id]?.removeFromParent()
            anchoredEntities[anchor.id] = nil
        }
    }

    // MARK: - Resource loading

    /// Builds an ARKit reference image from the bundled JPEG and the configured
    /// physical width (height is derived from the image's aspect ratio).
    private func loadReferenceImage() -> ReferenceImage? {
        guard let url = Bundle.main.url(forResource: referenceImageName, withExtension: "jpg"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            return nil
        }

        let aspectRatio = CGFloat(cgImage.height) / CGFloat(cgImage.width)
        let physicalSize = CGSize(
            width: bookCoverPhysicalWidth,
            height: bookCoverPhysicalWidth * aspectRatio
        )

        return ReferenceImage(cgimage: cgImage, physicalSize: physicalSize)
    }

    /// Loads the USDZ model bundled in the app.
    private func loadModel() async -> Entity? {
        do {
            return try await Entity(named: modelName, in: .main)
        } catch {
            statusMessage = "Impossibile caricare il modello \"\(modelName).usdz\": \(error.localizedDescription)"
            return nil
        }
    }
}
