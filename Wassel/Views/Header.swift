import SwiftUI

struct Header: View {
    let title: String
    var onEdit: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Text(title)
                .font(.title.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 52)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.backward")   // points right in RTL
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .communicationGlass(in: Circle(), tint: Theme.maroon, interactive: true)
                        .shadow(color: .black.opacity(0.15), radius: 5, y: 2)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("رجوع")
                Spacer()
                if let onEdit {
                    Button(action: onEdit) {
                        Image(systemName: "pencil.and.outline")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 44, height: 44)
                            .communicationGlass(in: Circle(), fallback: Theme.surface, interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("تعديل المحفوظات")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
}

#Preview {
    Header(title: "المحفوظات", onEdit: {})
        .environment(\.layoutDirection, .rightToLeft)
}
