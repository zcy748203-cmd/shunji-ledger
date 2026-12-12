# 瞬记（ShunJiLedger）· 原生 SwiftUI iPhone 记账 App（全能签版）

专为 iPhone 打造的原生 SwiftUI 记账应用（要求 iOS 17.0+），采用**单 Target 无多 Extension 结构**，天然兼容 **全能签** 签名安装，完全离线运行、零服务器依赖。

## 内置核心能力

- **你的 15 个专属支出分类**（5×3 网格排版 + 智能自动归类 + 商户偏好记忆）：
  `🚬 抽烟` `🍜 吃饭` `🥤 饮料` `👕 衣物` `🎟️ 彩票` `🎁 社交人情` `🎮 玩乐` `📱 数码订阅` `🏠 房租水电` `📚 学习` `💊 医疗` `🧻 生活用品` `🕳️ 烂账` `🚇 行程路费` `🛍️ 购物消费`
- **默认月度预算 ¥5,000**（首页实时进度条 + 超支预警，设置页随时可改）。
- **Apple Vision 原生离线中文图片 OCR**：选付款截图 / 小票照片，调用 iPhone 本地神经网络 0.3 秒识别，无需联网。
- **智能文字识别**：支持口语一句话（如 `中午吃饭35块`、`昨天买烟45`）、微信/支付宝付款文字、银行动账短信/消费邮件。
- **3 个原生 iOS `App Intents` 快捷指令动作（顶部悬浮弹窗，不跳转 Safari！）**：
  1. `瞬记 · 记一笔`：完美对接 Apple Pay「交易」自动触发、离开支付宝「App 已关闭」自动弹窗。
  2. `瞬记 · 识别文字记账`：对接银行消费邮件/短信自动化、或口语记账。
  3. `瞬记 · 识图自动记账`：快捷指令仅需 **2 步**（`截屏` → `瞬记 · 识图自动记账`），绑到侧边操作按钮或 iOS 18 控制中心，0.5 秒自动入账！
- **原生 Swift Charts 图表 + 一键导出 CSV**（通过 iOS 原生分享面板导出到 Apple Numbers / Excel）。

---

## 零 Mac 免费打包 `.ipa` 并用「全能签」安装（3 分钟完成）

本目录自带 **GitHub Actions 云端 macOS 编译工作流**（`.github/workflows/build-ipa.yml`），Windows 电脑无需 Mac 就能免费编译出 `.ipa`：

### 第 1 步：把本文件夹上传到 GitHub
1. 在 https://github.com 新建一个仓库（公开或私有都可以，私有仓库免费额度每月 2000 分钟，编译一次约 2 分钟）。
2. 把 `e:\ZCY\ios-quick-ledger-swift` 目录下的全部文件推送到该仓库（注意保留隐藏文件夹 `.github/workflows/build-ipa.yml`！）：
   ```powershell
   cd e:\ZCY\ios-quick-ledger-swift
   git init
   git add .
   git commit -m "Initial ShunJiLedger iOS app"
   git branch -M main
   git remote add origin https://github.com/你的用户名/你的仓库名.git
   git push -u origin main
   ```

### 第 2 步：下载云端编译好的未签名 `.ipa`
1. 打开你的 GitHub 仓库 → 点击顶部 **Actions** 标签页。
2. 等待 **Build Unsigned IPA (全能签可用)** 运行变绿（约 2~3 分钟）。
3. 点进该次构建记录 → 拉到最底部的 **Artifacts** → 点击下载 **`ShunJiLedger-unsigned-ipa`**，解压得到 **`ShunJiLedger-unsigned.ipa`**。

### 第 3 步：用「全能签」签名安装到 iPhone
1. 把 `ShunJiLedger-unsigned.ipa` 传到 iPhone（微信文件传输助手 / 隔空投送 / iCloud 云盘）。
2. 用 **全能签** 导入该 `.ipa` → 选择你的证书进行签名 → 安装到桌面。
3. 打开「瞬记」，到 **「快捷指令」Tab** 按界面内的 4 套方案绑定 Apple Pay / 离开支付宝 / 控制中心 2 步识图即可！
