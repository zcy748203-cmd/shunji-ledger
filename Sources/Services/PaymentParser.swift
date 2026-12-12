import Foundation

enum PaymentParser {
    private static let expenseRules: [(String, [String])] = [
        ("smoke", ["烟草", "香烟", "卷烟", "烟酒", "中华", "玉溪", "利群", "芙蓉王", "黄鹤楼", "炫赫门", "荷花", "电子烟", "悦刻", "relx", "烟弹", "抽烟", "买烟"]),
        ("lottery", ["彩票", "体彩", "福彩", "体育彩票", "福利彩票", "刮刮乐", "双色球", "大乐透", "足彩", "竞彩", "彩站", "投注站"]),
        ("drink", ["瑞幸", "luckin", "星巴克", "starbucks", "霸王茶姬", "喜茶", "奈雪", "蜜雪冰城", "古茗", "茶百道", "一点点", "沪上阿姨", "库迪", "manner", "咖啡", "奶茶", "茶饮", "饮品", "饮料", "柠檬茶", "可乐", "矿泉水", "果汁"]),
        ("food", ["美团外卖", "饿了么", "麦当劳", "肯德基", "kfc", "必胜客", "汉堡王", "塔斯汀", "萨莉亚", "海底捞", "西贝", "太二", "费大厨", "老乡鸡", "沙县", "兰州拉面", "麻辣烫", "烧烤", "火锅", "烤肉", "食堂", "餐厅", "饭店", "餐饮", "美食", "面馆", "米粉", "饺子", "包子", "早餐", "午餐", "晚餐", "宵夜", "外卖", "小龙虾", "炸鸡", "披萨", "寿司", "日料", "轻食", "烘焙", "面包", "蛋糕", "好利来", "鲍师傅", "吃饭"]),
        ("clothes", ["优衣库", "uniqlo", "zara", "h&m", "耐克", "nike", "阿迪达斯", "adidas", "李宁", "安踏", "lululemon", "迪卡侬", "波司登", "海澜之家", "服饰", "服装", "男装", "女装", "衣服", "衣物", "裤子", "鞋子", "运动鞋", "袜子", "内衣", "外套", "卫衣", "干洗", "洗衣"]),
        ("travel", ["滴滴", "高德打车", "花小猪", "曹操出行", "t3出行", "地铁", "公交", "乘车码", "交通卡", "羊城通", "一卡通", "深圳通", "12306", "高铁", "火车票", "中石化", "中石油", "加油", "充电桩", "停车", "捷停车", "高速", "etc", "哈啰", "青桔", "共享单车", "打车", "出租车", "网约车", "携程", "去哪儿", "飞猪", "同程", "酒店", "全季", "亚朵", "汉庭", "如家", "民宿", "机票", "航空", "机场", "路费"]),
        ("rent", ["国家电网", "南方电网", "电费", "水费", "燃气", "天然气", "煤气", "物业", "房租", "租金", "房东", "链家", "自如", "贝壳", "宽带", "供暖", "暖气", "水电"]),
        ("digital", ["apple", "app store", "icloud", "苹果", "openai", "chatgpt", "claude", "cursor", "github", "cloudflare", "google", "microsoft", "adobe", "notion", "wps", "百度网盘", "夸克", "会员", "vip", "svip", "订阅", "服务器", "域名", "数码", "充电器", "中国移动", "中国联通", "中国电信", "话费", "流量"]),
        ("fun", ["steam", "playstation", "xbox", "nintendo", "任天堂", "腾讯游戏", "网易游戏", "米哈游", "猫眼", "淘票票", "万达影城", "电影", "影院", "大麦", "演唱会", "网易云音乐", "qq音乐", "spotify", "bilibili", "b站", "爱奇艺", "优酷", "腾讯视频", "ktv", "剧本杀", "密室", "网吧", "网咖", "台球", "棋牌", "麻将", "足浴", "按摩", "酒吧", "健身", "门票", "乐园", "玩乐"]),
        ("medical", ["医院", "诊所", "门诊", "体检", "药房", "药店", "大药房", "叮当快药", "美团买药", "阿里健康", "京东健康", "牙科", "口腔", "眼科", "挂号", "医保", "医疗", "药品", "保健"]),
        ("daily", ["盒马", "山姆", "sam", "胖东来", "永辉", "大润发", "沃尔玛", "walmart", "costco", "叮咚买菜", "小象超市", "朴朴", "7-eleven", "711", "全家", "familymart", "罗森", "lawson", "便利蜂", "美宜佳", "便利店", "超市", "生鲜", "菜市场", "水果", "屈臣氏", "名创优品", "无印良品", "muji", "宜家", "ikea", "纸巾", "洗发水", "沐浴露", "牙膏", "洗衣液", "日用品", "生活用品", "理发", "剪发", "快递", "顺丰", "菜鸟"]),
        ("study", ["书店", "新华书店", "当当", "微信读书", "得到", "极客时间", "知乎", "课程", "培训", "考试", "报名费", "学费", "文具", "打印", "复印", "图书馆", "学习", "教材"]),
        ("social", ["红包", "转账", "礼金", "份子钱", "送礼", "鲜花", "花店", "聚餐", "请客", "代付", "人情", "随礼"]),
        ("bad_debt", ["烂账", "罚款", "违章", "滞纳金", "丢失", "赔款", "退改费", "手续费", "冤枉钱"]),
        ("shopping", ["淘宝", "天猫", "京东", "拼多多", "得物", "唯品会", "抖音商城", "小红书", "亚马逊", "丝芙兰", "百货", "商场", "购物", "化妆品", "护肤"])
    ]

    private static let incomeRules: [(String, [String])] = [
        ("salary", ["工资", "薪资", "奖金", "绩效", "报销", "补贴", "津贴"]),
        ("refund", ["退款", "退回", "返现", "理赔", "退票", "差价"]),
        ("transfer_in", ["收钱", "收款", "红包", "转账", "微信转账"]),
        ("invest", ["收益", "分红", "利息", "余额宝", "零钱通", "基金", "理财"])
    ]

    private static let amountNoisePattern = "(优惠|立减|满减|红包|抵扣|积分|返现|金币|补贴|原价|随机减|余额(?!宝)|剩余|订单号|交易单号|商户单号|单号|卡号|尾号|账单号|流水号|验证码|可用额度)"
    private static let merchantNoisePattern = "^(支付成功|付款成功|交易成功|收款成功|转账成功|已收钱|已存入零钱|待对方收款|向商家付款|向商户付款|完成|关闭|返回|确定|确认|取消|账单详情|查看账单|查看详情|交易详情|电子凭证|支付方式|付款方式|收款方|商户全称|商户名称|商品说明|交易时间|付款时间|支付时间|微信支付|支付宝|零钱|零钱通|花呗|余额宝|余额|优惠|已优惠|积分|点击查看|去看看|立即领取|服务评价|赞赏|摇一摇|扫一扫|收付款|全部|更多|中国移动|中国联通|中国电信|5g|4g|lte|wi-?fi|apple\\s*pay|wallet|钱包)$"

    static func normalize(_ input: String) -> String {
        var s = input
            .replacingOccurrences(of: "￥", with: "¥")
            .replacingOccurrences(of: "：", with: ":")
            .replacingOccurrences(of: "，", with: ",")
            .replacingOccurrences(of: "．", with: ".")
            .replacingOccurrences(of: "。", with: ".")
            .replacingOccurrences(of: "（", with: "(")
            .replacingOccurrences(of: "）", with: ")")
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        // 全角数字转半角
        s = String(String.UnicodeScalarView(s.unicodeScalars.map { scalar -> UnicodeScalar in
            if scalar.value >= 0xFF10 && scalar.value <= 0xFF19 {
                return UnicodeScalar(scalar.value - 0xFEE0) ?? scalar
            }
            return scalar
        }))
        // 修复 OCR 把小数点识别为 " · "
        s = replaceRegex(s, pattern: "(\\d)\\s*[·•‧.]\\s*(\\d)", template: "$1.$2")
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func guessCategory(
        merchant: String,
        note: String = "",
        rawText: String = "",
        type: TransactionType = .expense,
        memory: [String: String] = [:]
    ) -> String {
        let key = merchant.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !key.isEmpty, let remembered = memory[key] {
            return remembered
        }
        let haystack = "\(merchant) \(note) \(rawText)".lowercased()
        let rules = type == .income ? incomeRules : expenseRules
        for (catId, keywords) in rules {
            if keywords.contains(where: { haystack.contains($0.lowercased()) }) {
                return catId
            }
        }
        return type == .income ? "other_in" : "shopping"
    }

    static func parse(
        rawText: String = "",
        explicitAmount: Double? = nil,
        explicitMerchant: String = "",
        explicitMethod: PaymentMethod? = nil,
        explicitType: TransactionType? = nil,
        explicitCategory: String? = nil,
        note: String = "",
        banner: String = "⚡ 已自动识别",
        memory: [String: String] = [:]
    ) -> ParsedPayment {
        let text = normalize(rawText)

        // 1) 银行动账短信 / 消费邮件专用识别
        if explicitAmount == nil, !text.isEmpty, let sms = parseBankSms(text) {
            let finalType = explicitType ?? sms.type
            let finalMethod = explicitMethod ?? sms.method
            let finalMerchant = explicitMerchant.isEmpty ? sms.merchant : explicitMerchant
            let finalNote = note.isEmpty ? sms.note : note
            let catId = explicitCategory ?? guessCategory(merchant: finalMerchant, note: finalNote, rawText: text, type: finalType, memory: memory)
            return ParsedPayment(
                amount: sms.amount,
                merchant: finalMerchant,
                method: finalMethod,
                type: finalType,
                categoryId: catId,
                note: finalNote,
                date: extractRelativeDate(text),
                rawText: text,
                bannerText: banner
            )
        }

        let method = explicitMethod ?? detectMethod(text)
        let type = explicitType ?? detectType(text)

        var amount = explicitAmount
        var amountLineIdx = -1
        if amount == nil, !text.isEmpty {
            let extracted = extractStructuredAmount(text)
            amount = extracted.amount
            amountLineIdx = extracted.lineIndex
            if amount == nil {
                amount = extractNaturalAmount(text)
            }
        }

        var merchant = cleanMerchant(explicitMerchant)
        if merchant.isEmpty, !text.isEmpty {
            let lines = text.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if lines.count <= 2 && !matchesRegex(text, pattern: "(支付成功|付款成功|交易成功|收款方|商户名称)") {
                merchant = extractNaturalMerchant(text)
            }
            if merchant.isEmpty {
                merchant = extractStructuredMerchant(lines, amountLineIndex: amountLineIdx)
            }
            if merchant.isEmpty {
                merchant = extractNaturalMerchant(text)
            }
        }

        let date = extractRelativeDate(text)
        let catId = explicitCategory ?? guessCategory(merchant: merchant, note: note, rawText: text, type: type, memory: memory)

        return ParsedPayment(
            amount: amount,
            merchant: merchant,
            method: method,
            type: type,
            categoryId: catId,
            note: note,
            date: date,
            rawText: text,
            bannerText: banner
        )
    }

    // MARK: - 内部解析细节

    private static func detectMethod(_ text: String) -> PaymentMethod {
        let low = text.lowercased()
        if matchesRegex(low, pattern: "apple\\s*pay|apple\\s*card|wallet|钱包交易") { return .applepay }
        if matchesRegex(low, pattern: "微信支付|零钱通|零钱|微信转账|向商家付款|财付通|微信") { return .wechat }
        if matchesRegex(low, pattern: "支付宝|花呗|余额宝|蚂蚁|亲情卡") { return .alipay }
        if matchesRegex(low, pattern: "银行|信用卡|储蓄卡|银联") { return .card }
        if matchesRegex(low, pattern: "现金") { return .cash }
        return .wechat
    }

    private static func detectType(_ text: String) -> TransactionType {
        if matchesRegex(text, pattern: "(已收钱|收款成功|收到转账|退款成功|已退回|已存入零钱|转入成功|入账成功|收入|发工资|领工资|报销到账|中奖|收到红包|赚了)") {
            return .income
        }
        return .expense
    }

    private static func extractRelativeDate(_ text: String) -> Date {
        let now = Date()
        let cal = Calendar.current
        if text.contains("大前天") { return cal.date(byAdding: .day, value: -3, to: now) ?? now }
        if text.contains("前天") { return cal.date(byAdding: .day, value: -2, to: now) ?? now }
        if text.contains("昨天") || text.contains("昨日") { return cal.date(byAdding: .day, value: -1, to: now) ?? now }
        return now
    }

    private static func parseBankSms(_ text: String) -> (amount: Double, merchant: String, method: PaymentMethod, type: TransactionType, note: String)? {
        let isSms = matchesRegex(text, pattern: "【[^】]*银行[^】]*】")
            || matchesRegex(text, pattern: "(?:尾号|账户|储蓄卡|信用卡|借记卡)[\\s\\S]{0,40}(?:消费|支出|扣款|付款|快捷支付|入账|收入|转入)")
        guard isSms else { return nil }

        let cleaned = replaceRegex(text, pattern: "[,，.\\s]*(?:活期|可用|当前|账户|剩余)?(?:余额|可用额度)[^，,.\\n]*", template: "")
        let isIncome = matchesRegex(cleaned, pattern: "(收入|存入|入账|退款|转入|工资|发薪|到账)")
            && !matchesRegex(cleaned, pattern: "(消费|支出|扣款|快捷支付)")
        let type: TransactionType = isIncome ? .income : .expense

        let method: PaymentMethod
        if matchesRegex(cleaned, pattern: "财付通|微信支付|微信") { method = .wechat }
        else if matchesRegex(cleaned, pattern: "支付宝") { method = .alipay }
        else if matchesRegex(cleaned.lowercased(), pattern: "apple\\s*pay") { method = .applepay }
        else { method = .card }

        let amountPatterns = [
            "(?:消费|支出|扣款|付款|支付|转出|入账|收入|转入|存入|退款)[^\\d]{0,16}?(?:人民币|RMB|CNY|¥)?\\s*(\\d{1,3}(?:,\\d{3})*(?:\\.\\d{1,2})?|\\d+(?:\\.\\d{1,2})?)\\s*元?",
            "(?:人民币|RMB|CNY|¥)\\s*(\\d{1,3}(?:,\\d{3})*(?:\\.\\d{1,2})?|\\d+(?:\\.\\d{1,2})?)\\s*元?",
            "(\\d{1,3}(?:,\\d{3})*\\.\\d{2}|\\d+\\.\\d{2})\\s*元"
        ]
        var amount: Double?
        for pat in amountPatterns {
            if let cap = firstCapture(cleaned, pattern: pat), let v = parseMoney(cap) {
                amount = v
                break
            }
        }
        guard let validAmount = amount else { return nil }

        let merchantPatterns = [
            "商户(?:名称|全称)?\\s*:\\s*([^，,.\\n]+)",
            "(?:支付宝|微信支付|财付通)(?:支出|消费|扣款)?\\(([^()]{2,30})\\)",
            "在\\s*(?:财付通[-—]?|微信支付[-—]?|支付宝[-—]?|网联[-—]?)?([^，,.\\n]{2,28}?)(?:快捷支付|网上支付|条码支付|扫码支付|POS|消费|支付|支出|扣款)"
        ]
        var merchant = ""
        for pat in merchantPatterns {
            if let cap = firstCapture(cleaned, pattern: pat) {
                let m = replaceRegex(cleanMerchant(cap), pattern: "^(?:财付通|微信支付|支付宝)[-—\\s]+", template: "")
                if !m.isEmpty {
                    merchant = m
                    break
                }
            }
        }
        let bankName = firstCapture(text, pattern: "【([^】]+)】") ?? ""
        if merchant.isEmpty {
            merchant = method == .wechat ? "微信支付" : (method == .alipay ? "支付宝" : (bankName.isEmpty ? "银行卡消费" : bankName))
        }
        return (validAmount, merchant, method, type, bankName)
    }

    private static func extractStructuredAmount(_ text: String) -> (amount: Double?, lineIndex: Int) {
        let lines = text.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        var candidates: [(score: Double, val: Double, idx: Int)] = []

        for (i, line) in lines.enumerated() {
            if let cap = firstCapture(line, pattern: "(?:实付(?:款)?|实际支付|支付金额|付款金额|消费金额|交易金额|本次支付|金额)\\s*:?\\s*[+-]?\\s*¥?\\s*(\\d{1,3}(?:,\\d{3})*(?:\\.\\d{1,2})?|\\d+(?:\\.\\d{1,2})?)\\s*元?"),
               let val = parseMoney(cap) {
                candidates.append((120, val, i))
                continue
            }
            if matchesRegex(line, pattern: amountNoisePattern) { continue }
            if matchesRegex(line, pattern: "^\\d{1,2}:\\d{2}(:\\d{2})?$") { continue }
            if matchesRegex(line, pattern: "^\\d{4}[-/.年]\\d{1,2}") { continue }
            if matchesRegex(line, pattern: "^\\d+%$") { continue }

            if let cap = firstCapture(line, pattern: "^[+-]?\\s*¥\\s*(\\d{1,3}(?:,\\d{3})*(?:\\.\\d{1,2})?|\\d+(?:\\.\\d{1,2})?)$"),
               let val = parseMoney(cap) {
                candidates.append((100 - Double(i) * 0.5, val, i))
                continue
            }
            if let cap = firstCapture(line, pattern: "^[+-]?\\s*(\\d{1,3}(?:,\\d{3})*(?:\\.\\d{1,2})?|\\d+(?:\\.\\d{1,2})?)\\s*元$"),
               let val = parseMoney(cap) {
                candidates.append((100 - Double(i) * 0.5, val, i))
                continue
            }
            if let cap = firstCapture(line, pattern: "^[-+]\\s*(\\d{1,3}(?:,\\d{3})*\\.\\d{1,2}|\\d+\\.\\d{1,2})$"),
               let val = parseMoney(cap) {
                candidates.append((92 - Double(i) * 0.5, val, i))
                continue
            }
            if let cap = firstCapture(line, pattern: "¥\\s*(\\d{1,3}(?:,\\d{3})*(?:\\.\\d{1,2})?|\\d+(?:\\.\\d{1,2})?)"),
               let val = parseMoney(cap) {
                candidates.append((85 - Double(i) * 0.5, val, i))
                continue
            }
            if let cap = firstCapture(line, pattern: "(\\d{1,3}(?:,\\d{3})*(?:\\.\\d{1,2})?|\\d+(?:\\.\\d{1,2})?)\\s*元"),
               let val = parseMoney(cap) {
                candidates.append((85 - Double(i) * 0.5, val, i))
                continue
            }
            if let cap = firstCapture(line, pattern: "^(\\d{1,3}(?:,\\d{3})*\\.\\d{2}|\\d+\\.\\d{2})$"),
               let val = parseMoney(cap) {
                candidates.append((78 - Double(i) * 0.5, val, i))
            }
        }
        guard let best = candidates.max(by: { $0.score < $1.score }) else { return (nil, -1) }
        return (best.val, best.idx)
    }

    private static func extractNaturalAmount(_ text: String) -> Double? {
        var stripped = replaceRegex(text, pattern: "\\d{4}[-/.年]\\d{1,2}[-/.月]\\d{1,2}[日号]?", template: " ")
        stripped = replaceRegex(stripped, pattern: "\\d{1,2}月\\d{1,2}[日号]?", template: " ")
        stripped = replaceRegex(stripped, pattern: "\\d{1,2}[:点时]\\d{0,2}分?", template: " ")
        stripped = replaceRegex(stripped, pattern: "(?:尾号|卡号|单号|订单号)\\s*\\d+", template: " ")
        stripped = replaceRegex(stripped, pattern: "\\b(?:7-?11|7-eleven|12306|5g|4g|3g|2tb|1tb|\\d+gb|\\d+ml|\\d+g)\\b", template: " ")

        let patterns = [
            "(?:花了|花费|付了|支付了|消费了|用了|给了|转了|买了|收了|收入|支出|中了|输了|丢了|发了)\\s*¥?\\s*(\\d+(?:\\.\\d{1,2})?)\\s*(?:块钱|块|元|rmb)?",
            "¥\\s*(\\d+(?:,\\d{3})*(?:\\.\\d{1,2})?)",
            "(\\d+(?:,\\d{3})*(?:\\.\\d{1,2})?)\\s*(?:块钱|块|元|rmb|cny)",
            "(?:^|[^\\d.])(\\d+(?:\\.\\d{1,2})?)(?:[^\\d.]|$)"
        ]
        for pat in patterns {
            if let cap = firstCapture(stripped, pattern: pat), let val = parseMoney(cap) {
                return val
            }
        }
        return nil
    }

    private static func extractNaturalMerchant(_ text: String) -> String {
        var s = text.replacingOccurrences(of: "\n", with: " ")
        s = replaceRegex(s, pattern: "(?:大前天|前天|昨天|昨日|今天|今日|刚才|刚刚|刚|早上|上午|中午|下午|晚上|今晚|夜里)", template: " ")
        s = replaceRegex(s, pattern: "(?:用|通过|在)?(?:微信支付|微信|支付宝|apple\\s*pay|银行卡|信用卡|储蓄卡|花呗|零钱|余额宝|现金)(?:支付|付款|付了|扣款)?", template: " ")
        s = replaceRegex(s, pattern: "(?:花了|花费了?|支付了?|付款|付了|消费了?|用了|给了|支出|收入|收到|发了)", template: " ")
        s = replaceRegex(s, pattern: "[+-]?\\s*¥?\\s*\\d+(?:,\\d{3})*(?:\\.\\d{1,2})?\\s*(?:块钱|块|元|rmb|cny)?", template: " ")
        s = replaceRegex(s, pattern: "[，,.！!？?：:;；\\-—]+", template: " ")
        s = replaceRegex(s, pattern: "\\s+", template: " ").trimmingCharacters(in: .whitespaces)
        return (s.count >= 2 && s.count <= 32 && !isNoiseMerchant(s)) ? s : ""
    }

    private static func extractStructuredMerchant(_ lines: [String], amountLineIndex: Int) -> String {
        let labelPatterns = [
            "(?:收款方|商户全称|商户名称|收款商家|付款给|向商家付款|交易对象|商品说明|商家|来自)\\s*:?\\s*(.+)$",
            "^在\\s*(.+?)\\s*(?:消费|支付|付款|刷卡)",
            "^向\\s*(.+?)\\s*(?:付款|支付|转账)"
        ]
        for (i, line) in lines.enumerated() {
            for pat in labelPatterns {
                if let cap = firstCapture(line, pattern: pat) {
                    let m = cleanMerchant(cap)
                    if !m.isEmpty && !isNoiseMerchant(m) { return m }
                }
            }
            if matchesRegex(line, pattern: "^(收款方|商户全称|商户名称|商品说明|付款给|交易对象):?$"), i + 1 < lines.count {
                let m = cleanMerchant(lines[i + 1])
                if !m.isEmpty && !isNoiseMerchant(m) { return m }
            }
        }

        var order: [Int] = []
        if amountLineIndex >= 0 {
            for off in [-1, 1, -2, 2] {
                let idx = amountLineIndex + off
                if idx >= 0 && idx < lines.count { order.append(idx) }
            }
        }
        for i in lines.indices where !order.contains(i) { order.append(i) }
        for idx in order {
            let m = cleanMerchant(lines[idx])
            if !m.isEmpty && !isNoiseMerchant(m) { return m }
        }
        return ""
    }

    private static func isNoiseMerchant(_ line: String) -> Bool {
        let s = line.trimmingCharacters(in: .whitespaces)
        if s.count < 2 || s.count > 42 { return true }
        if matchesRegex(s, pattern: merchantNoisePattern) { return true }
        if matchesRegex(s, pattern: amountNoisePattern) { return true }
        if matchesRegex(s, pattern: "^[+-]?\\s*¥?\\s*\\d[\\d,.\\s]*元?$") { return true }
        if matchesRegex(s, pattern: "^\\d{1,2}:\\d{2}") { return true }
        if matchesRegex(s, pattern: "^\\d{4}[-/.年]\\d{1,2}") { return true }
        if matchesRegex(s, pattern: "^(支付方式|付款方式|使用|卡号|尾号|当前状态|账单分类|消费时间|创建时间|交易时间)") { return true }
        if matchesRegex(s, pattern: "(储蓄卡|信用卡)\\s*\\(\\d{4}\\)") { return true }
        return false
    }

    private static func cleanMerchant(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        s = replaceRegex(s, pattern: "^[>·•\\-—\\s]+", template: "")
        s = replaceRegex(s, pattern: "[>›.。!！,，;；\\s]+$", template: "")
        s = replaceRegex(s, pattern: "(?:支付成功|付款成功|交易成功)$", template: "")
        return s.trimmingCharacters(in: .whitespaces)
    }

    private static func parseMoney(_ raw: String) -> Double? {
        let cleaned = raw
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "¥", with: "")
            .replacingOccurrences(of: "元", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let v = Double(cleaned), v > 0, v < 10_000_000 else { return nil }
        return (v * 100).rounded() / 100
    }

    private static func matchesRegex(_ text: String, pattern: String) -> Bool {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return false }
        let range = NSRange(text.startIndex..., in: text)
        return regex.firstMatch(in: text, options: [], range: range) != nil
    }

    private static func firstCapture(_ text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range),
              match.numberOfRanges > 1,
              let swiftRange = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[swiftRange])
    }

    private static func replaceRegex(_ text: String, pattern: String, template: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return text }
        let range = NSRange(text.startIndex..., in: text)
        return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: template)
    }
}
