import Foundation
import SwiftUI

extension Notification.Name {
    static let shunJiDataDidChange = Notification.Name("shunJiDataDidChange")
}

/// 线程安全的文件存储层，主 App 与 App Intents 共用同一份账单数据
enum LedgerPersistence {
    private static let budgetKey = "shunji_monthly_budget_v1"
    private static let appearanceKey = "shunji_appearance_v1"
    private static let autoSaveKey = "shunji_auto_save_v1"
    private static let memoryKey = "shunji_merchant_memory_v1"

    static var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("shunji_transactions.json")
    }

    static func loadTransactions() -> [LedgerTransaction] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([LedgerTransaction].self, from: data)) ?? []
    }

    static func saveTransactions(_ items: [LedgerTransaction]) {
        let sorted = items.sorted { $0.date > $1.date }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(sorted) {
            try? data.write(to: fileURL, options: [.atomic])
        }
        NotificationCenter.default.post(name: .shunJiDataDidChange, object: nil)
    }

    static func upsert(_ tx: LedgerTransaction) {
        var list = loadTransactions()
        if let idx = list.firstIndex(where: { $0.id == tx.id }) {
            list[idx] = tx
        } else {
            list.insert(tx, at: 0)
        }
        if !tx.merchant.isEmpty {
            var mem = loadMerchantMemory()
            mem[tx.merchant.lowercased()] = tx.categoryId
            saveMerchantMemory(mem)
        }
        saveTransactions(list)
    }

    static func delete(id: String) {
        var list = loadTransactions()
        list.removeAll { $0.id == id }
        saveTransactions(list)
    }

    static var monthlyBudget: Double {
        get {
            if UserDefaults.standard.object(forKey: budgetKey) == nil { return 5000 }
            return UserDefaults.standard.double(forKey: budgetKey)
        }
        set { UserDefaults.standard.set(max(0, newValue), forKey: budgetKey) }
    }

    static var appearance: AppAppearance {
        get { AppAppearance(rawValue: UserDefaults.standard.string(forKey: appearanceKey) ?? "system") ?? .system }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: appearanceKey) }
    }

    static var autoSaveHighConfidence: Bool {
        get { UserDefaults.standard.bool(forKey: autoSaveKey) }
        set { UserDefaults.standard.set(newValue, forKey: autoSaveKey) }
    }

    static func loadMerchantMemory() -> [String: String] {
        (UserDefaults.standard.dictionary(forKey: memoryKey) as? [String: String]) ?? [:]
    }

    static func saveMerchantMemory(_ dict: [String: String]) {
        UserDefaults.standard.set(dict, forKey: memoryKey)
    }
}

@MainActor
final class LedgerStore: ObservableObject {
    @Published var transactions: [LedgerTransaction] = []
    @Published var selectedMonth: Date = Date()
    @Published var monthlyBudget: Double = 5000 {
        didSet { LedgerPersistence.monthlyBudget = monthlyBudget }
    }
    @Published var appearance: AppAppearance = .system {
        didSet { LedgerPersistence.appearance = appearance }
    }
    @Published var autoSaveHighConfidence: Bool = false {
        didSet { LedgerPersistence.autoSaveHighConfidence = autoSaveHighConfidence }
    }

    // 外部快捷指令 / URL Scheme 拉起自动弹窗状态
    @Published var pendingPrefill: ParsedPayment?
    @Published var showQuickAddSheet: Bool = false
    @Published var editingTransaction: LedgerTransaction?
    @Published var toastMessage: String?

    private var observer: NSObjectProtocol?

    init() {
        reload()
        observer = NotificationCenter.default.addObserver(
            forName: .shunJiDataDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.transactions = LedgerPersistence.loadTransactions()
            }
        }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    func reload() {
        transactions = LedgerPersistence.loadTransactions()
        monthlyBudget = LedgerPersistence.monthlyBudget
        appearance = LedgerPersistence.appearance
        autoSaveHighConfidence = LedgerPersistence.autoSaveHighConfidence
    }

    func save(_ tx: LedgerTransaction) {
        LedgerPersistence.upsert(tx)
        selectedMonth = tx.date
        showToast("✅ 已入账 \(tx.type == .income ? "+" : "-")¥\(tx.amount.rmbFormatted)")
    }

    func delete(_ id: String) {
        LedgerPersistence.delete(id: id)
        showToast("已删除账单")
    }

    func clearAll() {
        LedgerPersistence.saveTransactions([])
        showToast("已清空全部账单")
    }

    func shiftMonth(by value: Int) {
        if let next = Calendar.current.date(byAdding: .month, value: value, to: selectedMonth) {
            selectedMonth = next
        }
    }

    var monthTransactions: [LedgerTransaction] {
        let cal = Calendar.current
        return transactions.filter { cal.isDate($0.date, equalTo: selectedMonth, toGranularity: .month) }
    }

    var monthExpense: Double {
        monthTransactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }

    var monthIncome: Double {
        monthTransactions.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
    }

    func presentQuickAdd(prefill: ParsedPayment? = nil, editing: LedgerTransaction? = nil) {
        self.editingTransaction = editing
        self.pendingPrefill = prefill
        self.showQuickAddSheet = true
    }

    /// 处理自定义 URL Scheme: shunji://quick?amount=18.5&merchant=瑞幸咖啡&method=applepay 或 shunji://quick?ocr=...
    func handleIncomingURL(_ url: URL) {
        guard url.scheme?.lowercased() == "shunji" else { return }
        let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let query = Dictionary(uniqueKeysWithValues: (comps?.queryItems ?? []).map { ($0.name.lowercased(), $0.value ?? "") })

        let ocr = query["ocr"] ?? query["text"] ?? ""
        let amountVal = Double(query["amount"] ?? "")
        let merchant = query["merchant"] ?? ""
        let method = PaymentMethod(rawValue: (query["method"] ?? "").lowercased())
        let note = query["note"] ?? query["card"] ?? ""
        let auto = query["auto"] == "1"

        let parsed = PaymentParser.parse(
            rawText: ocr,
            explicitAmount: amountVal,
            explicitMerchant: merchant,
            explicitMethod: method,
            note: note,
            banner: ocr.isEmpty ? "⚡ 来自快捷指令自动触发" : "⚡ 已自动识别付款内容",
            memory: LedgerPersistence.loadMerchantMemory()
        )

        if (auto || autoSaveHighConfidence), let amt = parsed.amount, amt > 0 {
            let cat = LedgerCategory.find(type: parsed.type, id: parsed.categoryId)
            let tx = LedgerTransaction(
                type: parsed.type,
                amount: amt,
                categoryId: parsed.categoryId,
                merchant: parsed.merchant.isEmpty ? cat.name : parsed.merchant,
                method: parsed.method,
                note: parsed.note,
                date: parsed.date
            )
            save(tx)
        } else {
            presentQuickAdd(prefill: parsed)
        }
    }

    func exportCSVFileURL() -> URL {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd HH:mm"
        var lines = ["日期时间,收支类型,金额,分类,商户,支付方式,备注"]
        for tx in transactions {
            let fields = [
                df.string(from: tx.date),
                tx.type.label,
                String(format: "%.2f", tx.amount),
                tx.category.name,
                tx.merchant,
                tx.method.label,
                tx.note
            ].map { field -> String in
                if field.contains(",") || field.contains("\"") || field.contains("\n") {
                    return "\"\(field.replacingOccurrences(of: "\"", with: "\"\""))\""
                }
                return field
            }
            lines.append(fields.joined(separator: ","))
        }
        let csv = "\u{FEFF}" + lines.joined(separator: "\r\n")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("瞬记账单导出.csv")
        try? csv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    func loadDemoData() {
        let cal = Calendar.current
        let now = Date()
        func ago(_ days: Int, _ hour: Int, _ min: Int) -> Date {
            let base = cal.date(byAdding: .day, value: -days, to: now) ?? now
            return cal.date(bySettingHour: hour, minute: min, second: 0, of: base) ?? base
        }
        let demos: [LedgerTransaction] = [
            LedgerTransaction(type: .expense, amount: 18.5, categoryId: "drink", merchant: "瑞幸咖啡", method: .wechat, note: "生椰拿铁", date: ago(0, 9, 15)),
            LedgerTransaction(type: .expense, amount: 36.8, categoryId: "food", merchant: "美团外卖", method: .wechat, note: "午饭", date: ago(0, 12, 20)),
            LedgerTransaction(type: .expense, amount: 45.0, categoryId: "smoke", merchant: "便利店买烟", method: .wechat, note: "", date: ago(0, 17, 10)),
            LedgerTransaction(type: .expense, amount: 34.2, categoryId: "travel", merchant: "滴滴出行", method: .alipay, note: "打车回家", date: ago(1, 21, 5)),
            LedgerTransaction(type: .expense, amount: 20.0, categoryId: "lottery", merchant: "中国体育彩票", method: .wechat, note: "刮刮乐", date: ago(1, 18, 40)),
            LedgerTransaction(type: .expense, amount: 199.0, categoryId: "clothes", merchant: "优衣库", method: .applepay, note: "卫衣", date: ago(2, 16, 0)),
            LedgerTransaction(type: .expense, amount: 128.5, categoryId: "daily", merchant: "盒马鲜生", method: .alipay, note: "日用品采购", date: ago(3, 18, 30)),
            LedgerTransaction(type: .expense, amount: 68.0, categoryId: "digital", merchant: "iCloud+", method: .applepay, note: "2TB 订阅", date: ago(4, 10, 0)),
            LedgerTransaction(type: .income, amount: 200.0, categoryId: "transfer_in", merchant: "朋友 AA 餐费", method: .wechat, note: "聚餐均摊", date: ago(2, 20, 30))
        ]
        var list = LedgerPersistence.loadTransactions()
        list.append(contentsOf: demos)
        LedgerPersistence.saveTransactions(list)
        showToast("已填充 9 笔演示账单")
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if self.toastMessage == message {
                self.toastMessage = nil
            }
        }
    }
}
