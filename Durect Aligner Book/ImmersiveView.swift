//
//  ImmersiveView.swift
//  Durect Aligner Book
//
//  Created by Gianni Battista on 27/6/2026.
//

import SwiftUI
import RealityKit

struct ImmersiveView: View {

    @State private var anchorManager = BookAnchorManager()

    var body: some View {
        RealityView { content in
            // Host the entity that the image-tracking manager populates with
            // models as the book cover is recognised.
            content.add(anchorManager.rootEntity)
        }
        .task {
            // Start ARKit image tracking for as long as the immersive space is open.
            await anchorManager.runSession()
        }
        .onDisappear {
            anchorManager.stopSession()
        }
    }
}

#Preview(immersionStyle: .mixed) {
    ImmersiveView()
        .environment(AppModel())
}
