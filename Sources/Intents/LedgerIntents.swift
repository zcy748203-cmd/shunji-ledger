import AppIntents
import Foundation
import UniformTypeIdentifiers

enum PaymentMethodAppEnum: String, AppEnum {
    case wechat
    case alipay
    case applepay
    case card
    case cash
    case other

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "支付方式"

    static var caseDisplayRepresentations: [PaymentMethodAppEnum: DisplayRepresentation] = [
        .wechat: "微信支付",
        .alipay: "支付宝",
        .applepay: "Apple Pay",
        .card: "银行卡",
        .cash: "现金",
        .other: "其他"
    ]

    var toDomain: PaymentMethod {
        PaymentMethod(rawValue: rawValue) ?? .wechat
    }
}

enum ExpenseCategoryAppEnum: String, AppEnum {
    case smoke
    case food
    case drink
    case clothes
    case lottery
    case social
    case fun
    case digital
    case rent
    case study
    case medical
    case daily
    case bad_debt
    case travel
    case shopping

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "支出分类"

    static var caseDisplayRepresentations: [ExpenseCategoryAppEnum: DisplayRepresentation] = [
        .smoke: "🚬 抽烟",
        .food: "🍜 吃饭",
        .drink: "🥤 饮料",
        .clothes: "👕 衣物",
        .lottery: "🎟️ 彩票",
        .social: "🎁 社交人情",
        .fun: "🎮 玩乐",
        .digital: "📱 数码订阅",
        .rent: "🏠 房租水电",
        .study: "📚 学习",
        .medical: "💊 医疗",
        .daily: "🧻 生活用品",
        .bad_debt: "🕳️ 烂账",
        .travel: "🚇 行程路费",
        .shopping: "🛍️ 购物消费"
    ]
}

/// 动作 1：原生顶部悬浮弹窗极速记账（完美对接 Apple Pay「交易」触发 & 离开支付宝自动触发）
struct QuickAddExpenseIntent: AppIntent {
    static var title: LocalizedStringResource = "瞬记 · 记一笔"
    static var description = IntentDescription("快速记一笔账单，不跳转浏览器，支持 Apple Pay 交易自动化直接传参或顶部原生弹窗输入。")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "金额", requestValueDialog: IntentDialog("花了多少钱？"))
    var amount: Double

    @Parameter(title: "分类", requestValueDialog: IntentDialog("选一个账单分类"))
    var category: ExpenseCategoryAppEnum?

    @Parameter(title: "商户 / 说明", default: "")
    var merchant: String

    @Parameter(title: "支付方式", default: .wechat)
    var method: PaymentMethodAppEnum

    @Parameter(title: "备注", default: "")
    var note: String

    static var parameterSummary: some ParameterSummary {
        Summary("使用\(\.$method)记一笔 ¥\(\.$amount)") {
            \.$merchant
            \.$category
            \.$note
        }
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard amount > 0 else {
            return .result(dialog: "金额需大于 0")
        }
        let memory = LedgerPersistence.loadMerchantMemory()
        let resolvedCategoryId = category?.rawValue ?? PaymentParser.guessCategory(
            merchant: merchant,
            note: note,
            type: .expense,
            memory: memory
        )
        let cat = LedgerCategory.find(type: .expense, id: resolvedCategoryId)
        let finalMerchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? cat.name : merchant.trimmingCharacters(in: .whitespacesAndNewlines)

        let tx = LedgerTransaction(
            type: .expense,
            amount: amount,
            categoryId: resolvedCategoryId,
            merchant: finalMerchant,
            method: method.toDomain,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            date: Date()
        )
        LedgerPersistence.upsert(tx)

        return .result(dialog: "✅ 已记账：\(finalMerchant) -¥\(tx.amount.rmbFormatted)（\(cat.icon)\(cat.name)）")
    }
}

/// 动作 2：识别任意文字（口语、微信/支付宝 OCR、银行短信、消费邮件）并自动入账
struct ParseAndLogTextIntent: AppIntent {
    static var title: LocalizedStringResource = "瞬记 · 识别文字记账"
    static var description = IntentDescription("自动解析口语一句话、付款截屏文字、银行动账短信或消费提醒邮件，识别金额与分类并记账。")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "付款文字 / 短信 / 口语", requestValueDialog: IntentDialog("请说或粘贴付款文字，如：中午吃饭35块"))
    var text: String

    static var parameterSummary: some ParameterSummary {
        Summary("识别文字并自动记账：\(\.$text)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let memory = LedgerPersistence.loadMerchantMemory()
        let parsed = PaymentParser.parse(rawText: text, memory: memory)
        guard let amount = parsed.amount, amount > 0 else {
            return .result(dialog: "未能从文字中识别到有效金额，请打开「瞬记」手动记录。")
        }
        let cat = LedgerCategory.find(type: parsed.type, id: parsed.categoryId)
        let finalMerchant = parsed.merchant.isEmpty ? cat.name : parsed.merchant

        let tx = LedgerTransaction(
            type: parsed.type,
            amount: amount,
            categoryId: parsed.categoryId,
            merchant: finalMerchant,
            method: parsed.method,
            note: parsed.note,
            date: parsed.date
        )
        LedgerPersistence.upsert(tx)

        let sign = tx.type == .income ? "+" : "-"
        return .result(dialog: "✅ 已自动入账：\(finalMerchant) \(sign)¥\(tx.amount.rmbFormatted)（\(cat.icon)\(cat.name) · \(tx.method.shortLabel)）")
    }
}

/// 动作 3：直接传入付款截图 → Apple Vision 离线中文识图并自动入账（快捷指令只需 2 步：截屏 → 识图记账！）
struct ParseImageAndLogIntent: AppIntent {
    static var title: LocalizedStringResource = "瞬记 · 识图自动记账"
    static var description = IntentDescription("直接传入微信/支付宝付款截图，使用 iPhone 本地离线 Vision OCR 自动识别金额、商户与分类并入账。")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "付款截图", supportedTypeIdentifiers: ["public.image"])
    var screenshot: IntentFile

    static var parameterSummary: some ParameterSummary {
        Summary("识别付款截图 \(\.$screenshot) 并自动记账")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let ocrText = try await VisionOCRService.recognizeText(from: screenshot.data)
        let memory = LedgerPersistence.loadMerchantMemory()
        let parsed = PaymentParser.parse(rawText: ocrText, memory: memory)
        guard let amount = parsed.amount, amount > 0 else {
            return .result(dialog: "截图已读取文字，但未找到有效金额，请打开「瞬记」核对。")
        }
        let cat = LedgerCategory.find(type: parsed.type, id: parsed.categoryId)
        let finalMerchant = parsed.merchant.isEmpty ? cat.name : parsed.merchant

        let tx = LedgerTransaction(
            type: parsed.type,
            amount: amount,
            categoryId: parsed.categoryId,
            merchant: finalMerchant,
            method: parsed.method,
            note: parsed.note,
            date: parsed.date
        )
        LedgerPersistence.upsert(tx)

        let sign = tx.type == .income ? "+" : "-"
        return .result(dialog: "📷 识图已入账：\(finalMerchant) \(sign)¥\(tx.amount.rmbFormatted)（\(cat.icon)\(cat.name) · \(tx.method.shortLabel)）")
    }
}

struct ShunJiShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: QuickAddExpenseIntent(),
            phrases: [
                "用\(.applicationName)记一笔",
                "在\(.applicationName)快速记账"
            ],
            shortTitle: "记一笔",
            systemImageName: "yensign.circle.fill"
        )
        AppShortcut(
            intent: ParseAndLogTextIntent(),
            phrases: [
                "用\(.applicationName)识别文字记账"
            ],
            shortTitle: "文字记账",
            systemImageName: "text.viewfinder"
        )
        AppShortcut(
            intent: ParseImageAndLogIntent(),
            phrases: [
                "用\(.applicationName)识图记账"
            ],
            shortTitle: "识图记账",
            systemImageName: "camera.viewfinder"
        )
    }
}
