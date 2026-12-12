import Foundation
import SwiftUI

enum TransactionType: String, Codable, CaseIterable, Identifiable {
    case expense
    case income

    var id: String { rawValue }
    var label: String { self == .expense ? "支出" : "收入" }
}

enum PaymentMethod: String, Codable, CaseIterable, Identifiable {
    case wechat
    case alipay
    case applepay
    case card
    case cash
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .wechat: return "微信支付"
        case .alipay: return "支付宝"
        case .applepay: return "Apple Pay"
        case .card: return "银行卡"
        case .cash: return "现金"
        case .other: return "其他"
        }
    }

    var shortLabel: String {
        switch self {
        case .wechat: return "微信"
        case .alipay: return "支付宝"
        case .applepay: return "Apple Pay"
        case .card: return "银行卡"
        case .cash: return "现金"
        case .other: return "其他"
        }
    }

    var color: Color {
        switch self {
        case .wechat: return Color(hex: "#07C160")
        case .alipay: return Color(hex: "#1677FF")
        case .applepay: return .primary
        case .card: return Color(hex: "#FF9500")
        case .cash: return Color(hex: "#34C759")
        case .other: return Color(hex: "#8E8E93")
        }
    }
}

struct LedgerCategory: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let icon: String
    let colorHex: String

    var color: Color { Color(hex: colorHex) }

    static let expenseDefaults: [LedgerCategory] = [
        LedgerCategory(id: "smoke", name: "抽烟", icon: "🚬", colorHex: "#8E8E93"),
        LedgerCategory(id: "food", name: "吃饭", icon: "🍜", colorHex: "#FF6B4A"),
        LedgerCategory(id: "drink", name: "饮料", icon: "🥤", colorHex: "#C67C4E"),
        LedgerCategory(id: "clothes", name: "衣物", icon: "👕", colorHex: "#FF2D55"),
        LedgerCategory(id: "lottery", name: "彩票", icon: "🎟️", colorHex: "#FF9500"),
        LedgerCategory(id: "social", name: "社交人情", icon: "🎁", colorHex: "#FF6482"),
        LedgerCategory(id: "fun", name: "玩乐", icon: "🎮", colorHex: "#AF52DE"),
        LedgerCategory(id: "digital", name: "数码订阅", icon: "📱", colorHex: "#32ADE6"),
        LedgerCategory(id: "rent", name: "房租水电", icon: "🏠", colorHex: "#5856D6"),
        LedgerCategory(id: "study", name: "学习", icon: "📚", colorHex: "#30B0C7"),
        LedgerCategory(id: "medical", name: "医疗", icon: "💊", colorHex: "#FF3B30"),
        LedgerCategory(id: "daily", name: "生活用品", icon: "🧻", colorHex: "#34C759"),
        LedgerCategory(id: "bad_debt", name: "烂账", icon: "🕳️", colorHex: "#636366"),
        LedgerCategory(id: "travel", name: "行程路费", icon: "🚇", colorHex: "#007AFF"),
        LedgerCategory(id: "shopping", name: "购物消费", icon: "🛍️", colorHex: "#E84393")
    ]

    static let incomeDefaults: [LedgerCategory] = [
        LedgerCategory(id: "salary", name: "工资奖金", icon: "💼", colorHex: "#34C759"),
        LedgerCategory(id: "transfer_in", name: "收款红包", icon: "🧧", colorHex: "#FF3B30"),
        LedgerCategory(id: "refund", name: "退款返现", icon: "↩️", colorHex: "#007AFF"),
        LedgerCategory(id: "invest", name: "理财收益", icon: "📈", colorHex: "#FF9500"),
        LedgerCategory(id: "other_in", name: "其他收入", icon: "💰", colorHex: "#8E8E93")
    ]

    static func all(for type: TransactionType) -> [LedgerCategory] {
        type == .expense ? expenseDefaults : incomeDefaults
    }

    static func find(type: TransactionType, id: String) -> LedgerCategory {
        let list = all(for: type)
        return list.first(where: { $0.id == id }) ?? list.last!
    }
}

struct LedgerTransaction: Identifiable, Codable, Equatable {
    var id: String
    var type: TransactionType
    var amount: Double
    var categoryId: String
    var merchant: String
    var method: PaymentMethod
    var note: String
    var date: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        type: TransactionType = .expense,
        amount: Double,
        categoryId: String,
        merchant: String = "",
        method: PaymentMethod = .wechat,
        note: String = "",
        date: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.type = type
        self.amount = (amount * 100).rounded() / 100
        self.categoryId = categoryId
        self.merchant = merchant
        self.method = method
        self.note = note
        self.date = date
        self.updatedAt = updatedAt
    }

    var category: LedgerCategory {
        LedgerCategory.find(type: type, id: categoryId)
    }
}

struct ParsedPayment: Equatable {
    var amount: Double?
    var merchant: String
    var method: PaymentMethod
    var type: TransactionType
    var categoryId: String
    var note: String
    var date: Date
    var rawText: String
    var bannerText: String
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色模式"
        case .dark: return "深色模式"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

extension Double {
    var rmbFormatted: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: self)) ?? String(format: "%.2f", self)
    }
}
