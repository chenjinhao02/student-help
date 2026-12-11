import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: AppStore
    @State private var title = ""
    @State private var date = Date().addingTimeInterval(3600)
    @State private var repeatMode = "none"

    private var sorted: [ReminderItem] { store.reminders.sorted { $0.date < $1.date } }

    var body: some View {
        NavigationStack {
            List {
                Section("新建提醒") {
                    TextField("提醒内容，如：交读书报告", text: $title)
                    DatePicker("时间", selection: $date)
                    Picker("重复", selection: $repeatMode) {
                        Text("仅一次").tag("none")
                        Text("每天").tag("daily")
                        Text("每周").tag("weekly")
                    }
                    Button("保存提醒") { add() }
                        .disabled(title.trimmed.isEmpty)
                }

                Section("提醒列表") {
                    if sorted.isEmpty {
                        Text("暂无提醒，添加一条试试").foregroundStyle(.secondary)
                    }
                    ForEach(sorted) { r in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(r.title).font(.body.weight(.medium))
                            HStack(spacing: 6) {
                                Text(r.date.formatted(date: .abbreviated, time: .shortened))
                                if r.repeatMode != "none" {
                                    Text(r.repeatMode == "daily" ? "每天" : "每周")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6).padding(.vertical, 2)
                                        .background(Color.orange.opacity(0.15), in: Capsule())
                                        .foregroundStyle(.orange)
                                }
                                if r.repeatMode == "none" && r.date < Date() {
                                    Text("已过期").font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                    .onDelete { idx in
                        let targets = idx.map { sorted[$0] }
                        targets.forEach { NotificationManager.cancel($0.id) }
                        let ids = Set(targets.map { $0.id })
                        store.reminders.removeAll { ids.contains($0.id) }
                    }
                }

                Section {
                    Text("提醒通过系统本地通知触发，锁屏、退出应用都会响。首次保存提醒时请允许通知权限。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("日程提醒")
            .onAppear { NotificationManager.requestAuth() }
        }
    }

    private func add() {
        let r = ReminderItem(title: title.trimmed, date: date, repeatMode: repeatMode)
        store.reminders.append(r)
        NotificationManager.requestAuth()
        NotificationManager.schedule(r)
        title = ""
    }
}