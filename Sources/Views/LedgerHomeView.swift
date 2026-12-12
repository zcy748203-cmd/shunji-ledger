import SwiftUI

struct LedgerHomeView: View {
    @EnvironmentObject private var store: LedgerStore
    let onOpenTextRecognition: () -> Void
    let onOpenImageRecognition: () -> Void

    @State private var searchText = ""
    @State private var selectedMethod: PaymentMethod? = nil

    private var filteredTransactions: [LedgerTransaction] {
        store.monthTransactions.filter { tx in
            if let method = selectedMethod, tx.method != method { return false }
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if q.isEmpty { return true }
            return tx.merchant.lowercased().contains(q)
                || tx.note.lowercased().contains(q)
                || tx.category.name.lowercased().contains(q)
        }
    }

    private var groupedByDay: [(day: Date, items: [LedgerTransaction])] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: filteredTransactions) { cal.startOfDay(for: $0.date) }
        return dict.keys.sorted(by: >).map { ($0, dict[$0] ?? []) }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ScrollView {
                    VStack(spacing: 14) {
                        heroCard
                        filterBar

                        if groupedByDay.isEmpty {
                            emptyCard
                        } else {
                            ForEach(groupedByDay, id: \.day) { group in
                                daySection(day: group.day, items: group.items)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 92)
                }
                .background(Color(.systemGroupedBackground))

                Button {
                    store.presentQuickAdd()
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.accentColor, in: Circle())
                        .shadow(color: Color.accentColor.opacity(0.35), radius: 12, y: 6)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 18)
            }
            .navigationTitle("瞬记账本")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    monthSwitcher
                }
            }
        }
    }

    private var monthSwitcher: some View {
        HStack(spacing: 4) {
            Button { store.shiftMonth(by: -1) } label: {
                Image(systemName: "chevron.left")
                    .font(.caption.weight(.bold))
            }
            Text(monthString(store.selectedMonth))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
            Button { store.shiftMonth(by: 1) } label: {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color(.secondarySystemFill), in: Capsule())
    }

    private var heroCard: some View {
        let expense = store.monthExpense
        let income = store.monthIncome
        let balance = income - expense
        let budget = store.monthlyBudget
        let ratio = budget > 0 ? expense / budget : 0
        let pct = Int((ratio * 100).rounded())

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("本月支出")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                    Text("¥\(expense.rmbFormatted)")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
                Spacer()
                HStack(spacing: 6) {
                    Button(action: onOpenTextRecognition) {
                        Label("识文字", systemImage: "bolt.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(.white.opacity(0.18), in: Capsule())
                    }
                    Button(action: onOpenImageRecognition) {
                        Label("识图片", systemImage: "camera.viewfinder")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(.white.opacity(0.18), in: Capsule())
                    }
                }
            }

            Divider().overlay(.white.opacity(0.22))

            HStack {
                metricColumn(title: "本月收入", value: "¥\(income.rmbFormatted)")
                Spacer()
                metricColumn(title: "本月结余", value: "\(balance < 0 ? "-" : "")¥\(abs(balance).rmbFormatted)")
                Spacer()
                metricColumn(title: "记账笔数", value: "\(store.monthTransactions.count) 笔")
            }

            if budget > 0 {
                VStack(spacing: 6) {
                    HStack {
                        let remain = budget - expense
                        Text(remain >= 0
                             ? "月预算 ¥\(Int(budget)) · 剩余 ¥\(remain.rmbFormatted)"
                             : "月预算 ¥\(Int(budget)) · 超支 ¥\((-remain).rmbFormatted)")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.95))
                        Spacer()
                        Text("\(pct)%")
                            .font(.caption.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.25))
                            Capsule()
                                .fill(pct >= 100 ? Color(hex: "#FF6961") : (pct >= 80 ? Color(hex: "#FFD60A") : Color(hex: "#5AF085")))
                                .frame(width: max(6, geo.size.width * min(1, ratio)))
                        }
                    }
                    .frame(height: 6)
                }
                .padding(10)
                .background(.black.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color(hex: "#0A84FF"), Color(hex: "#0066E6"), Color(hex: "#3B5BDB")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .shadow(color: Color.blue.opacity(0.22), radius: 14, y: 8)
    }

    private func metricColumn(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.8))
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
    }

    private var filterBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜索商户、分类或备注...", text: $searchText)
                    .textInputAutocapitalization(.never)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    methodPill(title: "全部", active: selectedMethod == nil) { selectedMethod = nil }
                    ForEach([PaymentMethod.wechat, .alipay, .applepay, .card, .cash]) { m in
                        methodPill(title: m.shortLabel, active: selectedMethod == m) { selectedMethod = m }
                    }
                }
            }
        }
    }

    private func methodPill(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? .white : .secondary)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(active ? Color.accentColor : Color(.secondarySystemGroupedBackground), in: Capsule())
        }
    }

    private func daySection(day: Date, items: [LedgerTransaction]) -> some View {
        let dayExp = items.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
        let dayInc = items.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }

        return VStack(spacing: 6) {
            HStack {
                Text(friendlyDayString(day))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 10) {
                    if dayExp > 0 { Text("支 ¥\(dayExp.rmbFormatted)") }
                    if dayInc > 0 { Text("收 ¥\(dayInc.rmbFormatted)") }
                }
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { idx, tx in
                    Button {
                        store.presentQuickAdd(editing: tx)
                    } label: {
                        txRow(tx)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("编辑") { store.presentQuickAdd(editing: tx) }
                        Button("删除", role: .destructive) { store.delete(tx.id) }
                    }
                    if idx < items.count - 1 {
                        Divider().padding(.leading, 64)
                    }
                }
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func txRow(_ tx: LedgerTransaction) -> some View {
        let cat = tx.category
        return HStack(spacing: 12) {
            Text(cat.icon)
                .font(.title3)
                .frame(width: 40, height: 40)
                .background(cat.color.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                Text(tx.merchant.isEmpty ? cat.name : tx.merchant)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(tx.method.shortLabel)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(tx.method == .applepay ? .primary : tx.method.color)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(tx.method.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 5))
                    Text("\(cat.name) · \(timeString(tx.date))\(tx.note.isEmpty ? "" : " · \(tx.note)")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            Text("\(tx.type == .income ? "+" : "-")¥\(tx.amount.rmbFormatted)")
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(tx.type == .income ? Color.green : Color.primary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }

    private var emptyCard: some View {
        VStack(spacing: 10) {
            Text("🧾").font(.system(size: 42))
            Text(store.monthTransactions.isEmpty ? "本月还没有账单" : "没有匹配的记录")
                .font(.headline)
            Text("点击右下角 + 记一笔，或用右上角「识文字」「识图片」极速入账")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if store.monthTransactions.isEmpty {
                Button("填充演示账单体验图表") {
                    store.loadDemoData()
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 20)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private func monthString(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy年M月"
        return df.string(from: date)
    }

    private func timeString(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df.string(from: date)
    }

    private func friendlyDayString(_ date: Date) -> String {
        let cal = Calendar.current
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_CN")
        df.dateFormat = "M月d日 EEE"
        let base = df.string(from: date)
        if cal.isDateInToday(date) { return "今天 · \(base)" }
        if cal.isDateInYesterday(date) { return "昨天 · \(base)" }
        return base
    }
}
