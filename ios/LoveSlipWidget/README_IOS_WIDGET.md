# iOS 桌面组件接入步骤（Xcode）

`LoveSlipWidget.swift` 已放好，需在 Xcode 里加 Widget Extension 目标：

1. 用 Xcode 打开 `ios/Runner.xcworkspace`
2. File → New → Target → Widget Extension，Product Name 填 `LoveSlipWidget`
3. 取消 Include Configuration Intent（若有）
4. 用本目录 `LoveSlipWidget.swift` 替换自动生成的 Swift 文件
5. Runner 与 LoveSlipWidget 两个 Target 都开启 App Group：`group.com.loveslip.shared`
6. 真机运行后，长按主屏幕 → 添加组件 → 选 **中号（systemMedium）**，约 1/3 屏高度

Flutter 侧已通过 `home_widget` 写入同名 App Group。
