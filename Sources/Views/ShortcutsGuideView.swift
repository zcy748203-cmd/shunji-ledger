import SwiftUI

struct ShortcutsGuideView: View {
    @EnvironmentObject private var store: LedgerStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    simulatorCard

                    guideCard(
                        badge: "方案 1 · 100% 零操作全自动（最丝滑）",
                        badgeColor: .primary,
                        title: "Apple Pay 刷卡 → 自动顶部弹出 / 秒记",
                        steps: [
                            "打开 iPhone「快捷指令」→ 底部「自动化」→ 右上角「+」→ 选择「交易」",
                            "勾选全部银行卡/交通卡 → 选择「立即运行」→ 新建空白自动化",
                            "搜索并添加「瞬记 · 记一笔」（本 App 原生动作，不会跳 Safari！）",
                            "把金额设为「快捷指令输入 → 金额」，商户设为「商户」，支付方式选「Apple Pay」",
                            "以后刷 Apple Pay 自动在顶部弹出确认或直接自动入账！"
                        ]
                    )

                    guideCard(
                        badge: "方案 2 · 支付宝零手势自动弹出",
                        badgeColor: Color(hex: "#1677FF"),
                        title: "离开支付宝时自动弹出顶部记账窗",
                        steps: [
                            "「快捷指令」→「自动化」→「+」→ 选择「App」",
                            "选择「支付宝」→ 勾选「已关闭」→ 选择「立即运行」",
                            "添加「从菜单中选取」：选项 1「⚡ 记一笔」，选项 2「跳过」",
                            "在「记一笔」下添加「瞬记 · 记一笔」（或「瞬记 · 识别文字记账」）",
                            "每次用支付宝付完款切回桌面，顶部原生弹窗立刻出现，记完即走！"
                        ]
                    )

                    guideCard(
                        badge: "方案 3 · 控制中心 / 操作按钮 2 步识图秒记",
                        badgeColor: Color(hex: "#07C160"),
                        title: "微信 / 支付宝付款成功页 → 1 秒离线识图入账",
                        steps: [
                            "新建快捷指令，命名为「瞬记识图」",
                            "只需添加 2 个动作：①「截屏」 ②「瞬记 · 识图自动记账（输入选：截屏）」",
                            "将「瞬记识图」添加到 iPhone 15 Pro/16 侧边「操作按钮」或 iOS 18 下拉「控制中心」",
                            "微信/支付宝付完款按一下，0.5 秒本地离线识图自动入账，全程不离开当前页面！"
                        ]
                    )

                    guideCard(
                        badge: "方案 4 · 银行免费消费邮件 / 短信全自动",
                        badgeColor: Color(hex: "#FF9500"),
                        title: "收到银行消费邮件或短信 → 后台自动记账",
                        steps: [
                            "「快捷指令」→「自动化」→「+」→ 选择「电子邮件」或「信息」",
                            "发件人选银行，主题/内容包含「消费」→ 选「立即运行」",
                            "添加动作「瞬记 · 识别文字记账」，输入选「快捷指令输入 → 内容」",
                            "微信/支付宝绑卡消费收到通知即自动解析金额、商户与渠道入账！"
                        ]
                    )
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("快捷指令自动化")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var simulatorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("⚡ 立即模拟自动弹出效果").font(.headline)
            Text("点击下方场景模拟支付后自动识别并弹出记账窗：")
                .font(.caption)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                simButton(title: "💚 微信 · 瑞幸 ¥18.5", tint: Color(hex: "#07C160")) {
                    let p = PaymentParser.parse(rawText: "支付成功\n瑞幸咖啡\n¥18.50\n支付方式 零钱", banner: "⚡ 模拟微信支付自动识别")
                    store.presentQuickAdd(prefill: p)
                }
                simButton(title: "💙 支付宝 · 滴滴 ¥34.2", tint: Color(hex: "#1677FF")) {
                    let p = PaymentParser.parse(rawText: "支付成功\n34.20元\n收款方 滴滴出行\n花呗", banner: "⚡ 模拟支付宝自动识别")
                    store.presentQuickAdd(prefill: p)
                }
                simButton(title: " Apple Pay · 买烟 ¥45", tint: .primary) {
                    let p = PaymentParser.parse(explicitAmount: 45, explicitMerchant: "便利店烟酒", explicitMethod: .applepay, banner: "⚡ 模拟 Apple Pay 交易触发")
                    store.presentQuickAdd(prefill: p)
                }
                simButton(title: "🎟️ 微信 · 彩票 ¥20", tint: Color(hex: "#FF9500")) {
                    let p = PaymentParser.parse(rawText: "支付成功\n中国体育彩票\n¥20.00\n零钱", banner: "⚡ 模拟微信购买彩票识别")
                    store.presentQuickAdd(prefill: p)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private func simButton(title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private func guideCard(badge: String, badgeColor: Color, title: String, steps: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(badge)
                .font(.caption2.weight(.bold))
                .foregroundStyle(badgeColor)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(badgeColor.opacity(0.14), in: Capsule())

            Text(title).font(.subheadline.weight(.bold))

            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                    HStack(alignment: .top, spacing: 6) {
                        Text("\(idx + 1).")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.accentColor)
                        Text(step)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}

struct SettingsView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var budgetInput: String = ""
    @State private var showClearConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                Section("预算与外观") {
                    HStack {
                        Text("月度预算 (¥)")
                        Spacer()
                        TextField("5000", text: $budgetInput)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 110)
                            .onSubmit { saveBudget() }
                        Button("保存") { saveBudget() }
                            .font(.caption.weight(.semibold))
                    }

                    Picker("外观主题", selection: $store.appearance) {
                        ForEach(AppAppearance.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }

                    Toggle("URL Scheme 触发时自动直接入账", isOn: $store.autoSaveHighConfidence)
                }

                Section("数据导出与管理") {
                    ShareLink(item: store.exportCSVFileURL()) {
                        Label("导出 CSV 表格（适配 Excel / Numbers）", systemImage: "tablecells")
                    }

                    Button {
                        store.loadDemoData()
                    } label: {
                        Label("填充演示账单（体验图表）", systemImage: "sparkles")
                    }

                    Button(role: .destructive) {
                        showClearConfirm = true
                    } label: {
                        Label("清空全部本地账单", systemImage: "trash")
                    }
                }

                Section("关于瞬记") {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.0.0（原生 SwiftUI + 全能签版）")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("自定义 URL Scheme")
                        Spacer()
                        Text("shunji://quick")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                budgetInput = String(Int(store.monthlyBudget))
            }
            .confirmationDialog("确定清空全部本地账单吗？建议先导出 CSV 备份。", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清空全部", role: .destructive) { store.clearAll() }
            }
        }
    }

    private func saveBudget() {
        if let v = Double(budgetInput), v >= 0 {
            store.monthlyBudget = v
            store.showToast("已更新月度预算 ¥\(Int(v))")
        }
    }
}
