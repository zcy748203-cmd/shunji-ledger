import Charts
import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var statsType: TransactionType = .expense

    private var typedTransactions: [LedgerTransaction] {
        store.monthTransactions.filter { $0.type == statsType }
    }

    private var totalAmount: Double {
        typedTransactions.reduce(0) { $0 + $1.amount }
    }

    private struct CategoryStat: Identifiable {
        let id: String
        let category: LedgerCategory
        let amount: Double
        let count: Int
        let pct: Double
    }

    private var categoryStats: [CategoryStat] {
        let grouped = Dictionary(grouping: typedTransactions, by: \.categoryId)
        return grouped.map { id, items in
            let amt = items.reduce(0) { $0 + $1.amount }
            return CategoryStat(
                id: id,
                category: LedgerCategory.find(type: statsType, id: id),
                amount: amt,
                count: items.count,
                pct: totalAmount > 0 ? (amt / totalAmount) * 100 : 0
            )
        }
        .sorted { $0.amount > $1.amount }
    }

    private struct DailyStat: Identifiable {
        let id: Int
        let day: Int
        let amount: Double
    }

    private var dailyStats: [DailyStat] {
        let cal = Calendar.current
        let range = cal.range(of: .day, in: .month, for: store.selectedMonth) ?? 1..<31
        var map: [Int: Double] = [:]
        for tx in typedTransactions {
            let d = cal.component(.day, from: tx.date)
            map[d, default: 0] += tx.amount
        }
        return range.map { DailyStat(id: $0, day: $0, amount: map[$0] ?? 0) }
    }

    private var methodStats: [(method: PaymentMethod, amount: Double)] {
        let grouped = Dictionary(grouping: typedTransactions, by: \.method)
        return PaymentMethod.allCases.compactMap { m in
            let amt = (grouped[m] ?? []).reduce(0) { $0 + $1.amount }
            return amt > 0 ? (m, amt) : nil
        }
        .sorted { $0.amount > $1.amount }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("类型", selection: $statsType) {
                        Text("支出统计").tag(TransactionType.expense)
                        Text("收入统计").tag(TransactionType.income)
                    }
                    .pickerStyle(.segmented)

                    donutCard
                    dailyBarCard
                    methodCard
                    rankingCard
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("消费统计")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 4) {
                        Button { store.shiftMonth(by: -1) } label: { Image(systemName: "chevron.left").font(.caption.weight(.bold)) }
                        Text(monthLabel).font(.subheadline.weight(.semibold)).monospacedDigit()
                        Button { store.shiftMonth(by: 1) } label: { Image(systemName: "chevron.right").font(.caption.weight(.bold)) }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color(.secondarySystemFill), in: Capsule())
                }
            }
        }
    }

    private var monthLabel: String {
        let df = DateFormatter()
        df.dateFormat = "yyyy年M月"
        return df.string(from: store.selectedMonth)
    }

    private var donutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("分类占比").font(.headline)
                Spacer()
                Text("总计 ¥\(totalAmount.rmbFormatted)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            if categoryStats.isEmpty {
                Text("本月暂无此类记录")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                HStack(spacing: 16) {
                    Chart(categoryStats) { item in
                        SectorMark(
                            angle: .value("金额", item.amount),
                            innerRadius: .ratio(0.62),
                            angularInset: 1.5
                        )
                        .foregroundStyle(item.category.color)
                        .cornerRadius(4)
                    }
                    .frame(width: 150, height: 150)
                    .overlay {
                        VStack(spacing: 2) {
                            Text(statsType == .expense ? "总支出" : "总收入")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text("¥\(Int(totalAmount))")
                                .font(.subheadline.weight(.bold))
                                .monospacedDigit()
                        }
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        ForEach(categoryStats.prefix(5)) { item in
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(item.category.color)
                                    .frame(width: 8, height: 8)
                                Text("\(item.category.icon) \(item.category.name)")
                                    .font(.caption)
                                    .lineLimit(1)
                                Spacer()
                                Text(String(format: "%.1f%%", item.pct))
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                            }
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var dailyBarCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("每日趋势").font(.headline)
                Spacer()
                let days = max(1, dailyStats.count)
                Text("日均 ¥\((totalAmount / Double(days)).rmbFormatted)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            Chart(dailyStats) { item in
                BarMark(
                    x: .value("日期", item.day),
                    y: .value("金额", item.amount)
                )
                .foregroundStyle(Color.accentColor.gradient)
                .cornerRadius(3)
            }
            .chartXAxis {
                AxisMarks(values: [1, 5, 10, 15, 20, 25, dailyStats.count])
            }
            .frame(height: 150)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var methodCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("支付渠道分布").font(.headline)
            if methodStats.isEmpty {
                Text("暂无数据").font(.caption).foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(methodStats, id: \.method) { item in
                        HStack {
                            Text(item.method.label)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(item.method == .applepay ? .primary : item.method.color)
                            Spacer()
                            Text("¥\(item.amount.rmbFormatted)")
                                .font(.caption.weight(.bold))
                                .monospacedDigit()
                        }
                        .padding(10)
                        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var rankingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("分类排行").font(.headline)
            if categoryStats.isEmpty {
                Text("暂无排行数据").font(.caption).foregroundStyle(.secondary)
            } else {
                ForEach(categoryStats) { item in
                    HStack(spacing: 10) {
                        Text(item.category.icon)
                            .font(.body)
                            .frame(width: 34, height: 34)
                            .background(item.category.color.opacity(0.16), in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.category.name).font(.subheadline.weight(.semibold))
                                Text("\(item.count)笔 · \(String(format: "%.1f%%", item.pct))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("¥\(item.amount.rmbFormatted)")
                                    .font(.subheadline.weight(.bold))
                                    .monospacedDigit()
                            }
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color(.tertiarySystemFill))
                                    Capsule()
                                        .fill(item.category.color)
                                        .frame(width: max(4, geo.size.width * (item.pct / 100.0)))
                                }
                            }
                            .frame(height: 6)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}
