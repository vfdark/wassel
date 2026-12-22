import SwiftUI

struct CategoryTile: View {
    let title: String
    let icon: String
    var height: CGFloat = 80
    var isSelected = false

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon == "ticket" ? "ticket.fill" : icon)
                .font(.system(size: 30))
                .foregroundStyle(Theme.maroon)
                .overlay {
                    if icon == "ticket" {          // plane on the travel ticket
                        Image(systemName: "airplane")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.blue)
                    }
                }
                .frame(height: 34)
            Text(title).font(.system(size: 16)).foregroundStyle(.black)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .card()
        .overlay(RoundedRectangle(cornerRadius: 16)
            .stroke(Theme.maroon, lineWidth: isSelected ? 2 : 0))
    }
}

#Preview {
    CategoryTile(title: "مقهى", icon: "cup.and.saucer.fill")
        .frame(width: 100)
}
