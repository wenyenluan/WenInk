import SwiftUI

@main
struct WenInkApp: App {
    var body: some Scene {
        WindowGroup { Guide() }
    }
}

struct Guide: View {
    @State private var sample = ""
    var body: some View {
        NavigationStack {
            List {
                Section("加入文言鍵盤") {
                    Text("1   開啟「設定」→「一般」→「鍵盤」。")
                    Text("2   點選「鍵盤」→「新增鍵盤」→ WenInk。")
                    Text("3   點下方輸入框，長按地球鍵切換到文言。")
                }
                Section("試打看看") {
                    TextField("在這裡輸入 ㄍㄨㄛ", text: $sample, axis: .vertical)
                        .lineLimit(2...5).autocorrectionDisabled()
                    Text("長按 WenInk 空格鍵切換繁簡。候選列仍顯示「國」，點選後會輸入「国」。")
                    Text("可省略聲調直接連打，例如「ㄋㄧㄏㄠ」。一聲請短按空格鍵。可以繼續拼下一個字，再按 ↵確認整句。")
                    Button("清空試打內容") { sample = "" }
                }
                Section("隱私") {
                    Text("離線處理，不需要完整取用權。鍵盤只記住繁簡偏好。系統提供的文字替代詞只在記憶體內比對。")
                    NavigationLink("開源授權與致謝") {
                        ScrollView {
                            Text(Bundle.main.url(forResource: "Notices", withExtension: "txt")
                                .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "")
                                .font(.footnote).padding()
                        }.navigationTitle("開源授權")
                    }
                }
            }.navigationTitle("文言 WenInk").tint(.teal)
        }
    }
}
