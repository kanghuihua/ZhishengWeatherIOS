import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.skyTheme) private var theme

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()
                Form {
                    Section("外观") {
                        Picker("界面", selection: Binding(
                            get: { store.interfaceStyle },
                            set: { store.interfaceStyle = $0 }
                        )) {
                            ForEach(InterfaceStyle.allCases) { style in
                                Text(style.rawValue).tag(style)
                            }
                        }
                        Picker("深浅色", selection: Binding(
                            get: { store.appearanceMode },
                            set: { store.appearanceMode = $0 }
                        )) {
                            ForEach(AppearanceMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                    }
                    .listRowBackground(theme.card)

                    Section("天气") {
                        Toggle("使用华氏度 °F", isOn: $store.useFahrenheit)
                        Toggle("显示穿搭建议", isOn: $store.showOutfit)
                        Toggle("显示天气小提示", isOn: $store.showAdvice)
                        Button {
                            Task { await store.refresh(force: true) }
                        } label: {
                            Label("立即刷新当前城市", systemImage: "arrow.clockwise")
                        }
                    }
                    .listRowBackground(theme.card)

                    Section("日历") {
                        Label("事项保存在本机，可选择同步到系统日历", systemImage: "calendar")
                            .font(theme.font(13))
                            .foregroundStyle(theme.secondary)
                    }
                    .listRowBackground(theme.card)

                    Section("关于") {
                        HStack {
                            Text("枳生天气 iOS")
                            Spacer()
                            Text("1.0.0")
                                .foregroundStyle(theme.secondary)
                        }
                        Text("看天气，也看见天空。没有广告，不用登录。")
                            .font(theme.font(13))
                            .foregroundStyle(theme.secondary)
                        Link("上游开源项目 ZhishengWeather", destination: URL(string: "https://github.com/zhishengplus/ZhishengWeather")!)
                        Link("天气数据 Open-Meteo", destination: URL(string: "https://open-meteo.com/")!)
                        Text("本 iOS 版按 MIT 许可证复刻上游界面与核心功能，并新增日历。第三方声明见源码 THIRD_PARTY_NOTICES.md。")
                            .font(theme.font(12))
                            .foregroundStyle(theme.secondary)
                    }
                    .listRowBackground(theme.card)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
