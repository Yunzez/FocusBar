//
//  ThemeManager.swift
//  FocusBar
//
//  Created by Codex on 12/26/25.
//

import SwiftUI
#if os(macOS)
import AppKit
#endif

@MainActor
final class ThemeManager: ObservableObject {
    @AppStorage("theme.secondaryColorHex") private var secondaryColorHex: String = "#4F8BFF" {
        didSet { updateSecondaryColorFromStorage() }
    }
    @AppStorage("theme.preferDarkAppearance") var preferDarkAppearance: Bool = false {
        didSet { objectWillChange.send() }
    }

    @Published private(set) var secondaryColor: Color = Color(hex: "#4F8BFF")

    init() {
        updateSecondaryColorFromStorage()
    }

    func updateSecondaryColor(_ color: Color) {
        secondaryColor = color
        secondaryColorHex = color.hexString ?? secondaryColorHex
        objectWillChange.send()
    }

    private func updateSecondaryColorFromStorage() {
        secondaryColor = Color(hex: secondaryColorHex)
        objectWillChange.send()
    }
}

private extension Color {
    init(hex: String) {
        self = Color(hex: hex, defaultColor: .accentColor)
    }

    init(hex: String, defaultColor: Color) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")).uppercased()
        guard sanitized.count == 6,
              let rgb = UInt64(sanitized, radix: 16) else {
            self = defaultColor
            return
        }
        let r = Double((rgb & 0xFF0000) >> 16) / 255.0
        let g = Double((rgb & 0x00FF00) >> 8) / 255.0
        let b = Double(rgb & 0x0000FF) / 255.0
        self = Color(red: r, green: g, blue: b)
    }

    var hexString: String? {
        #if os(macOS)
        guard let nsColor = NSColor(self).usingColorSpace(.deviceRGB) else { return nil }
        let r = Int(nsColor.redComponent * 255)
        let g = Int(nsColor.greenComponent * 255)
        let b = Int(nsColor.blueComponent * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
        #else
        return nil
        #endif
    }
}
