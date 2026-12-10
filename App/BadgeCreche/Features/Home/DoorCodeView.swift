import SwiftUI

/// Code de la porte de la crèche, masqué par défaut : un toucher l'affiche, et il se masque de nouveau
/// dès que l'app passe en arrière-plan (aperçu du sélecteur d'apps compris).
struct DoorCodeView: View {
    let code: String

    @Environment(\.scenePhase) private var scenePhase
    @State private var isRevealed = false

    var body: some View {
        Button {
            isRevealed.toggle()
        } label: {
            HStack(spacing: 12) {
                Label("Code de la porte", systemImage: "door.left.hand.closed")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(isRevealed ? code : String(repeating: "•", count: max(4, code.count)))
                    .font(.title2.monospaced().weight(.semibold))
                    .foregroundStyle(.primary)
                    .privacySensitive()
                Image(systemName: isRevealed ? "eye.slash" : "eye")
                    .foregroundStyle(Color.appcTint)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isRevealed ? "Code de la porte : \(code)" : "Code de la porte, masqué")
        .accessibilityHint(isRevealed ? "Touchez pour le masquer" : "Touchez pour l'afficher")
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { isRevealed = false }
        }
    }
}
