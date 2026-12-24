import SwiftUI

struct CategoryTile: View {
    let title: String
    let icon: String
    var height: CGFloat = 80
    var isSelected = false

    var body: some View {
        VStack(spacing: 8) {
            symbol
                .foregroundStyle(Theme.maroon)
                .frame(height: 34)
            Text(title)
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color(.label))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .frame(minHeight: height)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(
                    Theme.maroon,
                    lineWidth: isSelected ? 2 : 0
                )
                .allowsHitTesting(false)
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder private var symbol: some View {
        switch icon {
        case "ticket":          // travel: ticket with a plane
            Image(systemName: "ticket.fill")
                .font(.system(size: 30))
                .overlay {
                    Image(systemName: "airplane")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(.systemBackground))
                }
        case "doc.text":        // paperwork: page with quote marks
            VStack(spacing: 3) {
                Image(systemName: "quote.opening").font(.system(size: 11, weight: .black))
                Capsule().frame(width: 12, height: 2)
                Capsule().frame(width: 12, height: 2)
            }
            .frame(width: 23, height: 29)
            .overlay(RoundedRectangle(cornerRadius: 5).stroke(lineWidth: 2.5))
        case "laptopcomputer":  // work: laptop with glare lines
            VStack(spacing: 1) {
                Text("//")
                    .font(.system(size: 9, weight: .bold))
                    .environment(\.layoutDirection, .leftToRight)
                    .frame(width: 22, height: 15)
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(lineWidth: 2.5))
                Capsule().frame(width: 30, height: 2.5)
            }
        case "more":
            Image(systemName: "square.grid.3x3.square.badge.ellipsis")
                .font(.system(size: 28))
        default:
            Image(systemName: icon).font(.system(size: 30))
        }
    }
}

#Preview {
    CategoryTile(title: "مقهى", icon: "cup.and.saucer.fill")
        .frame(width: 100)
}
