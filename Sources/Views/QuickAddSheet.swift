import PhotosUI
import SwiftUI

struct QuickAddSheet: View {
    @EnvironmentObject private var store: LedgerStore
    @Environment(\.dismiss) private var dismiss

    let existing: LedgerTransaction?
    let prefill: ParsedPayment?
    let onSwitchToText: () -> Void
    let onSwitchToImage: () -> Void

    @State private var txType: TransactionType = .expense
    @State private var amountText: String = ""
    @State private var merchant: String = ""
    @State private var method: PaymentMethod = .wechat
    @State private var categoryId: String = "food"
    @State private var note: String = ""
    @State private var date: Date = Date()
    @State private var categoryLocked = false
    @State private var showDeleteConfirm = false
    @FocusState private var amountFocused: Bool

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let banner = prefill?.bannerText, !banner.isEmpty {
                        HStack(spacing: 6) {
                            Text(banner)
                                .font(.caption.weight(.semibold))
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
                    }

                    if existing == nil {
                        HStack(spacing: 8) {
                            Button(action: onSwitchToText) {
                                Label("文字识别", systemImage: "bolt.fill")
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
                            }
                            Button(action: onSwitchToImage) {
                                Label("识图 / 截图", systemImage: "camera.viewfinder")
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }

                    Picker("收支", selection: $txType) {
                        Text("支出").tag(TransactionType.expense)
                        Text("收入").tag(TransactionType.income)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: txType) { _, newType in
                        categoryLocked = false
                        categoryId = PaymentParser.guessCategory(
                            merchant: merchant,
                            type: newType,
                            memory: LedgerPersistence.loadMerchantMemory()
                        )
                    }

                    // 大号金额输入框
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("¥")
                            .font(.title.weight(.bold))
                            .foregroundStyle(.secondary)
                        TextField("0.00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .multilineTextAlignment(.center)
                            .focused($amountFocused)
                            .frame(maxWidth: 220)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))

                    // 支付方式
                    VStack(alignment: .leading, spacing: 8) {
                        Text("支付方式").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(PaymentMethod.allCases) { m in
                                    Button {
                                        method = m
                                    } label: {
                                        Text(m.label)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(method == m ? Color.accentColor : .primary)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .background(
                                                method == m ? Color.accentColor.opacity(0.14) : Color(.secondarySystemGroupedBackground),
                                                in: Capsule()
                                            )
                                            .overlay(
                                                Capsule().stroke(method == m ? Color.accentColor : .clear, lineWidth: 1.5)
                                            )
                                    }
                                }
                            }
                        }
                    }

                    // 商户与时间
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("商户 / 说明").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                            TextField("如：瑞幸咖啡", text: $merchant)
                                .font(.subheadline)
                                .onChange(of: merchant) { _, val in
                                    guard !categoryLocked else { return }
                                    categoryId = PaymentParser.guessCategory(
                                        merchant: val,
                                        type: txType,
                                        memory: LedgerPersistence.loadMerchantMemory()
                                    )
                                }
                        }
                        .padding(10)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 4) {
                            Text("时间").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                            DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                                .labelsHidden()
                                .scaleEffect(0.92, anchor: .leading)
                        }
                        .padding(10)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                    }

                    // 15 分类网格（5x3）
                    VStack(alignment: .leading, spacing: 8) {
                        Text("选择分类").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(LedgerCategory.all(for: txType)) { cat in
                                let active = categoryId == cat.id
                                Button {
                                    categoryId = cat.id
                                    categoryLocked = true
                                } label: {
                                    VStack(spacing: 4) {
                                        Text(cat.icon).font(.title3)
                                        Text(cat.name)
                                            .font(.caption2.weight(active ? .bold : .medium))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .foregroundStyle(active ? Color.accentColor : .primary)
                                    .background(
                                        active ? Color.accentColor.opacity(0.14) : Color(.secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 12)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(active ? Color.accentColor : .clear, lineWidth: 1.5)
                                    )
                                }
                            }
                        }
                    }

                    // 备注
                    VStack(alignment: .leading, spacing: 4) {
                        Text("备注（可选）").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                        TextField("添加备注...", text: $note)
                            .font(.subheadline)
                    }
                    .padding(10)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))

                    Button(action: submit) {
                        Text(submitLabel)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(existing == nil ? "记一笔" : "编辑账单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                if existing != nil {
                    ToolbarItem(placement: .destructiveAction) {
                        Button("删除", role: .destructive) { showDeleteConfirm = true }
                    }
                }
            }
            .confirmationDialog("确定删除这笔账单吗？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("删除", role: .destructive) {
                    if let id = existing?.id { store.delete(id) }
                    dismiss()
                }
            }
            .onAppear(perform: populateInitialValues)
        }
    }

    private var submitLabel: String {
        if let val = Double(amountText), val > 0 {
            return existing == nil ? "确认入账 ¥\(val.rmbFormatted)" : "保存修改 ¥\(val.rmbFormatted)"
        }
        return existing == nil ? "确认入账" : "保存修改"
    }

    private func populateInitialValues() {
        if let tx = existing {
            txType = tx.type
            amountText = String(format: "%.2f", tx.amount)
            merchant = tx.merchant
            method = tx.method
            categoryId = tx.categoryId
            note = tx.note
            date = tx.date
            categoryLocked = true
        } else if let p = prefill {
            txType = p.type
            amountText = p.amount.map { String(format: "%.2f", $0) } ?? ""
            merchant = p.merchant
            method = p.method
            categoryId = p.categoryId
            note = p.note
            date = p.date
            categoryLocked = false
            if amountText.isEmpty { amountFocused = true }
        } else {
            txType = .expense
            categoryId = "food"
            amountFocused = true
        }
    }

    private func submit() {
        let cleaned = amountText.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
        guard let val = Double(cleaned), val > 0 else {
            amountFocused = true
            return
        }
        let tx = LedgerTransaction(
            id: existing?.id ?? UUID().uuidString,
            type: txType,
            amount: val,
            categoryId: categoryId,
            merchant: merchant.trimmingCharacters(in: .whitespacesAndNewlines),
            method: method,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            date: date,
            updatedAt: Date()
        )
        store.save(tx)
        dismiss()
    }
}

// MARK: - 智能文字识别弹窗
struct TextRecognitionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onRecognized: (ParsedPayment) -> Void

    @State private var inputText = ""
    private let examples = ["中午吃饭35块", "微信买烟45", "买双色球彩票20元", "昨天支付宝打车28.5"]

    private var liveParsed: ParsedPayment? {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return PaymentParser.parse(
            rawText: trimmed,
            banner: "⚡ 已智能识别文字",
            memory: LedgerPersistence.loadMerchantMemory()
        )
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("输入或用键盘麦克风说一句话，也可以直接粘贴微信/支付宝付款文字或银行扣款短信：")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(examples, id: \.self) { ex in
                            Button(ex) { inputText = ex }
                                .font(.caption)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                        }
                    }
                }

                TextEditor(text: $inputText)
                    .frame(minHeight: 130)
                    .padding(8)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))

                if let p = liveParsed {
                    let cat = LedgerCategory.find(type: p.type, id: p.categoryId)
                    HStack {
                        Text("\(cat.icon) \(p.merchant.isEmpty ? cat.name : p.merchant) · \(cat.name) · \(p.method.shortLabel)")
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        Spacer()
                        Text(p.amount.map { "\(p.type == .income ? "+" : "-")¥\($0.rmbFormatted)" } ?? "待识别金额")
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                    }
                    .padding(12)
                    .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
                }

                Button {
                    if let p = liveParsed { onRecognized(p) }
                } label: {
                    Text("识别并弹出记账")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(liveParsed == nil ? Color.gray : Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
                }
                .disabled(liveParsed == nil)

                Spacer()
            }
            .padding(16)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("⚡ 智能文字识别")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
        }
    }
}

// MARK: - Apple Vision 离线图片识图弹窗
struct ImageRecognitionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onRecognized: (ParsedPayment) -> Void

    @State private var selectedItem: PhotosPickerItem?
    @State private var previewImage: UIImage?
    @State private var ocrText = ""
    @State private var isProcessing = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                            .foregroundStyle(Color.secondary.opacity(0.4))
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))

                        if let img = previewImage {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(8)
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 36))
                                    .foregroundStyle(Color.accentColor)
                                Text("点击选择微信/支付宝付款截图或小票照片")
                                    .font(.subheadline.weight(.semibold))
                                Text("使用 iPhone 原生 Apple Vision 离线中文识别，0 流量")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(20)
                        }
                    }
                    .frame(height: 220)
                }
                .onChange(of: selectedItem) { _, newItem in
                    guard let newItem else { return }
                    Task { await processPhoto(newItem) }
                }

                if isProcessing {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("正在离线识别图片文字...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                if let err = errorMessage {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                if !ocrText.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("识别到的文字（可微调）")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextEditor(text: $ocrText)
                            .frame(height: 100)
                            .padding(6)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        let parsed = PaymentParser.parse(
                            rawText: ocrText,
                            banner: "📷 Apple Vision 离线识图成功",
                            memory: LedgerPersistence.loadMerchantMemory()
                        )
                        onRecognized(parsed)
                    } label: {
                        Text("确认并弹出记账")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
                    }
                }

                Spacer()
            }
            .padding(16)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("📷 离线图片识账")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
        }
    }

    private func processPhoto(_ item: PhotosPickerItem) async {
        isProcessing = true
        errorMessage = nil
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let uiImg = UIImage(data: data) else {
                errorMessage = "无法加载图片"
                isProcessing = false
                return
            }
            previewImage = uiImg
            let text = try await VisionOCRService.recognizeText(from: uiImg)
            ocrText = text
        } catch {
            errorMessage = error.localizedDescription
        }
        isProcessing = false
    }
}
