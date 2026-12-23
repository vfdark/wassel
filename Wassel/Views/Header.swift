import SwiftUI

struct Header: View {
    let title: String
    var onEdit: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Text(title).font(.system(size: 30, weight: .semibold))
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.backward")   // points right in RTL
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Theme.maroon.opacity(0.9), in: Circle())
                        .shadow(color: .black.opacity(0.15), radius: 5, y: 2)
                }
                Spacer()
                if let onEdit {
                    Button(action: onEdit) {
                        Image(systemName: "pencil.and.outline")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundStyle(Theme.maroon)
                            .frame(width: 40, height: 40)
                            .shadow(color: .black.opacity(0.12), radius: 5, y: 3)
                    }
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
