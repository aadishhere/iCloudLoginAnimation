//
//  ContentView.swift
//  iCloudLoginAnimation
//
//  Created by Aadish Jain on 30/03/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        AppleLoginAnimation(
            logo: "apple",
            images: ["messages", "app-store", "find-my", "music", "cloud", "files", "wallet", "photos"]
        )
    }
}

#Preview {
    ContentView()
}
