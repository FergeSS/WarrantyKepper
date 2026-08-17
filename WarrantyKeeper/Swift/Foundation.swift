import SwiftUI
import CoreData
import UserNotifications

enum Palette {
    static let peach = Color(red: 1, green: 212 / 255, blue: 168 / 255)
    static let ink = Color(red: 32 / 255, green: 27 / 255, blue: 27 / 255)
    static let secondary = Color(red: 89 / 255, green: 79 / 255, blue: 79 / 255)
    static let gradientTop = Color(red: 1, green: 215 / 255, blue: 159 / 255)
    static let gradientBottom = Color(red: 1, green: 156 / 255, blue: 157 / 255)
    static let red = Color(red: 237 / 255, green: 33 / 255, blue: 60 / 255)
    static let coral = Color(red: 254 / 255, green: 81 / 255, blue: 104 / 255)
    static let card = Color(red: 1, green: 239 / 255, blue: 181 / 255).opacity(0.4)
    static let canvas = Color(red: 240 / 255, green: 239 / 255, blue: 244 / 255)
    static let menu = Color(red: 1, green: 249 / 255, blue: 226 / 255)
    static let gray = Color(red: 236 / 255, green: 236 / 255, blue: 236 / 255)
}

extension Font {
    static func ysabeau(_ weight: YsabeauWeight, size: CGFloat) -> Font {
        .custom(weight.rawValue, size: size)
    }
}

enum YsabeauWeight: String {
    case black = "YsabeauInfant-Black"
    case extraBold = "YsabeauInfant-ExtraBold"
    case semiBold = "YsabeauInfant-SemiBold"
    case medium = "YsabeauInfant-Medium"
}

@MainActor
final class LanguageStore: ObservableObject {
    @Published private(set) var code: String

    init() {
        if let saved = UserDefaults.standard.string(forKey: "appLang") {
            code = saved
        } else {
            code = "en"
            UserDefaults.standard.set("en", forKey: "appLang")
        }
    }

    func set(_ code: String) {
        guard code == "en" || code == "ru" else { return }
        self.code = code
        UserDefaults.standard.set(code, forKey: "appLang")
    }

    func text(_ key: String) -> String {
        guard let path = Bundle.main.path(forResource: code, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return key }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }

    func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: Locale(identifier: code), arguments: arguments)
    }
}

extension Date {
    func displayDate() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter.string(from: self)
    }

    func addingWarranty(days: Int64) -> Date {
        addingTimeInterval(TimeInterval(days) * 86_400)
    }
}

enum CategoryCatalog {
    static let keys = [
        "Home appliances", "Electronics", "Furniture and interior",
        "Clothing, footwear, accessories", "Transport and sports", "Other"
    ]

    @MainActor static func title(_ index: Int, language: LanguageStore) -> String {
        language.text(keys[min(max(index, 0), keys.count - 1)])
    }
}

@MainActor
final class ItemStore: ObservableObject {
    let container: NSPersistentContainer
    @Published private(set) var items: [Item] = []

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "DataBase")
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error { assertionFailure("Core Data: \(error.localizedDescription)") }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        reload()
    }

    func reload() {
        let request = Item.fetchRequest()
        items = (try? container.viewContext.fetch(request)) ?? []
    }

    func item(with id: NSManagedObjectID) -> Item? {
        try? container.viewContext.existingObject(with: id) as? Item
    }

    func inCategory(_ category: Int?) -> [Item] {
        guard let category else { return items }
        return items.filter { Int($0.category) == category }
    }

    var repaired: [Item] { items.filter(\.isRepair) }

    var expiring: [Item] {
        let now = Date()
        let month = Calendar.current.date(byAdding: .month, value: 1, to: now) ?? now
        return items.filter {
            guard let bought = $0.dateBuy, $0.durationWarranty > 0 else { return false }
            let end = bought.addingWarranty(days: $0.durationWarranty)
            return end >= now && end <= month
        }
    }

    @discardableResult
    func save(draft: ProductDraft, editing item: Item? = nil) -> Item {
        let value = item ?? Item(context: container.viewContext)
        value.title = draft.title
        value.category = Int64(draft.category)
        value.dateBuy = draft.purchaseDate
        value.desc = draft.comment
        value.documentsLocation = draft.documentsLocation
        value.durationWarranty = Int64(draft.warrantyMonths * 30)
        value.condition = 0
        value.photoItem = draft.itemPhoto
        value.photoDocuments = try? NSKeyedArchiver.archivedData(withRootObject: draft.documents, requiringSecureCoding: false) as NSObject
        value.isRepair = draft.isRepair
        value.startRepair = draft.isRepair ? draft.repairStart : nil
        value.endRepair = draft.isRepair ? draft.repairEnd : nil
        persist()
        scheduleReminder(for: value)
        return value
    }

    func delete(_ item: Item) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notificationID(for: item)])
        container.viewContext.delete(item)
        persist()
    }

    private func persist() {
        if container.viewContext.hasChanges { try? container.viewContext.save() }
        reload()
    }

    private func notificationID(for item: Item) -> String {
        item.objectID.uriRepresentation().absoluteString
    }

    private func scheduleReminder(for item: Item) {
        guard let purchase = item.dateBuy else { return }
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        center.removePendingNotificationRequests(withIdentifiers: [notificationID(for: item)])
        let warrantyEnd = purchase.addingWarranty(days: item.durationWarranty)
        guard let fireDate = Calendar.current.date(byAdding: .month, value: -1, to: warrantyEnd), fireDate > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Warranty Keeper"
        content.body = item.title ?? ""
        content.sound = .default
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let request = UNNotificationRequest(identifier: notificationID(for: item), content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
        center.add(request)
    }
}

struct ProductDraft {
    var title = ""
    var warrantyMonths = 0
    var purchaseDate = Date()
    var category = 0
    var itemPhoto: Data?
    var documents: [Data] = []
    var documentsLocation = ""
    var isRepair = false
    var repairStart = Date()
    var repairEnd = Date()
    var comment = ""

    init() {}

    init(item: Item) {
        title = item.title ?? ""
        warrantyMonths = Int(item.durationWarranty / 30)
        purchaseDate = item.dateBuy ?? Date()
        category = Int(item.category)
        itemPhoto = item.photoItem
        documentsLocation = item.documentsLocation ?? ""
        isRepair = item.isRepair
        repairStart = item.startRepair ?? Date()
        repairEnd = item.endRepair ?? Date()
        comment = item.desc ?? ""
        if let archived = item.photoDocuments as? Data,
           let values = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, NSData.self], from: archived) as? [Data] {
            documents = values
        }
    }
}

enum AppRoute: Hashable {
    case products(Int)
    case search
    case add
    case detail(NSManagedObjectID)
    case edit(NSManagedObjectID)
    case policy
}

@MainActor
final class AppRouter: ObservableObject {
    @Published var path: [AppRoute] = []
    @Published var title = "Warranty Keeper"
    @Published var selectedTab = 0

    func push(_ route: AppRoute) { path.append(route) }
    func back() { if !path.isEmpty { path.removeLast() } }
    func home(tab: Int) {
        path.removeAll()
        selectedTab = tab
    }
}
