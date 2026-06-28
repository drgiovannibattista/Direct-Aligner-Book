//
//  ContentView.swift
//  Durect Aligner Book
//
//  Created by Gianni Battista on 27/6/2026.
//

import SwiftUI
import RealityKit

struct ContentView: View {

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "book.closed")
                .font(.system(size: 64))
                .foregroundStyle(.tint)

            Text("Direct Aligner Book")
                .font(.largeTitle.bold())

            Text("Apri lo spazio immersivo e inquadra la copertina del libro: comparirà il modello 3D ancorato sopra di essa.")
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 460)

            ToggleImmersiveSpaceButton()
        }
        .padding(40)
    }
}

#Preview(windowStyle: .automatic) {
    ContentView()
        .environment(AppModel())
}
