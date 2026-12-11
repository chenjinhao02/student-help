import SwiftUI

struct DailyView: View {
    @EnvironmentObject var store: AppStore
    @State private var date = Date()
    @State private var newText = ""
    @State private var newTime = Date()
    @State private var useTime = false

    private var dayCourses: [Course] {
        store.courses.filter { $0.day == date.weekdayIndex }.sorted { $0.start < $1.start }
    }
    private var dayTasks: [DailyTask] {
        store.tasks.filter { $0.date == date.dayString }
            .sorted { ($0.time.isEmpty ? "99:99" : $0.time) < ($1.time.isEmpty ? "99:99" : $1.time) }
    }
    private var doneCount: Int { dayTasks.filter { $0.done }.count }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                        .datePickerStyle(.compact)
                }

                Section("今日课程") {
                    if dayCourses.isEmpty {
                        Text("这一天没有课 🎉").foregroundStyle(.secondary)
                    } else {
                        ForEach(dayCourses) { c in
                            HStack(spacing: 10) {
                                Text("\(c.start)-\(c.end)节")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8).padding(.vertical, 5)
                                    .background(Palette.color(c.colorIndex).opacity(0.15), in: Capsule())
                                    .foregroundStyle(Palette.color(c.colorIndex))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.name).font(.body.weight(.semibold))
                                    Text([c.teacher, c.room, AppStore.periodTimes[c.start - 1] + " 开始"]
                                        .filter { !$0.isEmpty }.joined(separator: " · "))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section("每日安排") {
                    if !dayTasks.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("已完成 \(doneCount)/\(dayTasks.count)")
                                .font(.caption).foregroundStyle(.secondary)
                            ProgressView(value: Double(doneCount), total: Double(max(dayTasks.count, 1)))
                        }
                    }
                    HStack {
                        TextField("添加一项安排…", text: $newText)
                            .onSubmit(addTask)
                        Button("添加", action: addTask)
                            .disabled(newText.trimmed.isEmpty)
                    }
                    Toggle("指定时间", isOn: $useTime)
                    if useTime {
                        DatePicker("时间", selection: $newTime, displayedComponents: .hourAndMinute)
                    }
                    ForEach(dayTasks) { t in
                        HStack(spacing: 10) {
                            Button {
                                if let i = store.tasks.firstIndex(where: { $0.id == t.id }) {
                                    store.tasks[i].done.toggle()
                                }
                            } label: {
                                Image(systemName: t.done ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(t.done ? .green : .gray)
                                    .font(.title3)
                            }
                            .buttonStyle(.plain)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t.text)
                                    .strikethrough(t.done)
                                    .foregroundStyle(t.done ? .secondary : .primary)
                                if !t.time.isEmpty {
                                    Text(t.time).font(.caption.bold()).foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                    .onDelete { idx in
                        let ids = idx.map { dayTasks[$0].id }
                        store.tasks.removeAll { ids.contains($0.id) }
                    }
                }
            }
            .navigationTitle("每日安排")
        }
    }

    private func addTask() {
        let text = newText.trimmed
        guard !text.isEmpty else { return }
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        store.tasks.append(DailyTask(date: date.dayString,
                                     time: useTime ? f.string(from: newTime) : "",
                                     text: text))
        newText = ""
    }
}