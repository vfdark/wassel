import Foundation
import Observation

enum PhraseCategory: String, CaseIterable, Codable, Identifiable {
    // Order = right-to-left, top-to-bottom in "All categories"
    case education, transport, health
    case shopping, cafe, restaurant
    case home, work, paperwork
    case travel, entertainment, sport
    case people, help, other

    var id: Self { self }

    var title: String {
        switch self {
        case .education: "تعليم"
        case .transport: "تنقل"
        case .health: "صحه"
        case .shopping: "تسوق"
        case .cafe: "مقهى"
        case .restaurant: "مطعم"
        case .home: "منزل"
        case .work: "عمل"
        case .paperwork: "معاملات"
        case .travel: "سفر"
        case .entertainment: "ترفيه"
        case .sport: "رياضة"
        case .people: "معارف"
        case .help: "مساعدة"
        case .other: "اخرى"
        }
    }

    var icon: String {
        switch self {
        case .education: "graduationcap"
        case .transport: "bus.fill"
        case .health: "cross.case"
        case .shopping: "bag"
        case .cafe: "cup.and.saucer.fill"
        case .restaurant: "fork.knife"
        case .home: "house"
        case .work: "laptopcomputer"
        case .paperwork: "doc.text"
        case .travel: "ticket"
        case .entertainment: "theatermask.and.paintbrush"
        case .sport: "figure.run.treadmill"
        case .people: "person.3"
        case .help: "questionmark.bubble"
        case .other: "folder"
        }
    }
}
