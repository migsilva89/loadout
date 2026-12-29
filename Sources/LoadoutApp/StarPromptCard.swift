import AppKit
import SwiftUI
import LoadoutCore

/// The card asking for a star: icon, one question, one sentence, two buttons. A card in the
/// corner rather than a sheet or an alert, so it never stands between somebody and their work —
/// ignoring it is as easy as answering it. When it appears is `StarPrompt`'s decision.
struct StarPromptCard: View {
    let onStar: () -> Void
    let onNotNow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 32, height: 32)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Enjoying Loadout?")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(V2.text)
                    Text("A star on GitHub helps more people find it.")
                        .font(.system(size: 12))
                        .foregroundStyle(V2.textMid)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 8) {
                Spacer()
                Button("Not now", action: onNotNow)
                    .buttonStyle(.plain)
                    .foregroundStyle(V2.textMid)
                    .padding(.horizontal, 6)
                    .pointingHand()
                Button(action: onStar) {
                    Label("Star on GitHub", systemImage: "star.fill")
                }
                .help(StarPrompt.repository.absoluteString)
                .pointingHand()
            }
        }
        .padding(14)
        .frame(width: 320)
        .background(V2.popover, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(V2.hairline, lineWidth: 0.5))
        .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
    }
}
