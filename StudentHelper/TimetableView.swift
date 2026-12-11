import SwiftUI

struct TimetableView: View {
    @EnvironmentObject var store: AppStore
    @State private var editing: Course?
    @State private var showingNew = false
    @State private var newDay = 1
    @State private var newPeriod = 1

    private let colW: CGFloat = 56
    private let rowH: CGFloat = 54
    private let timeW: CGFloat = 38
    private let gap: CGFloat = 2

    var body: some View {
        NavigationStack {
            ScrollView([.horizontal, .vertical]) {
                VStack(alignment: .leading, spacing: gap) {
                    // 表头
                    HStack(spacing: gap) {
                        Text("节次").font(.caption2).frame(width: timeW, height: 30)
                        ForEach(1...7, id: \.self) { d in
                            Text(weekdayName(d))
                                .font(.caption.bold())
                                .foregroundStyle(d == Date().weekdayIndex ? Color.blue : Color.secondary)
                                .frame(width: colW, height: 30)
                                .background(d == Date().weekdayIndex ? Color.blue.opacity(0.1) : .clear,
                                            in: RoundedRectangle(cornerRadius: 6))
                        }
                    }
                    ZStack(alignment: .topLeading) {
                        // 背景格子
                        VStack(spacing: gap) {
                            ForEach(1...12, id: \.self) { p in
                                HStack(spacing: gap) {
                                    VStack(spacing: 0) {
                                        Text("\(p)").font(.caption2.bold())
                                        Text(AppStore.periodTimes[p - 1]).font(.system(size: 8))
                                    }
                                    .foregroundStyle(.secondary)
                                    .frame(width: timeW, height: rowH)
                                    ForEach(1...7, id: \.self) { d in
                                        Button {
                                            newDay = d; newPeriod = p; showingNew = true
                                        } label: {
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(Color(.systemGray6))
                                                .frame(width: colW, height: rowH)
                                        }
                                    }
                                }
                            }
                        }
                        // 课程块
                        ForEach(store.courses) { c in
                            Button { editing = c } label: {
                                VStack(spacing: 2) {
                                    Text(c.name)
                                        .font(.system(size: 11, weight: .bold))
                                        .lineLimit(4)
                                    if !c.room.isEmpty {
                                        Text(c.room).font(.system(size: 9)).opacity(0.9)
                                    }
                                }
                                .foregroundStyle(.white)
                                .padding(2)
                                .frame(width: colW,
                                       height: CGFloat(c.end - c.start + 1) * rowH + CGFloat(c.end - c.start) * gap)
                                .background(Palette.color(c.colorIndex).gradient,
                                            in: RoundedRectangle(cornerRadius: 8))
                            }
                            .offset(x: timeW + gap + CGFloat(c.day - 1) * (colW + gap),
                                    y: CGFloat(c.start - 1) * (rowH + gap))
                        }
                    }
                }
                .padding(8)
            }
            .navigationTitle("课程表")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        newDay = Date().weekdayIndex; newPeriod = 1; showingNew = true
                    } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showingNew) {
                CourseEditView(course: Course(name: "", day: newDay, start: newPeriod,
                                              end: min(newPeriod + 1, 12),
                                              colorIndex: store.courses.count % Palette.colors.count),
                               isNew: true)
            }
            .sheet(item: $editing) { c in
                CourseEditView(course: c, isNew: false)
            }
        }
    }
}

struct CourseEditView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State var course: Course
    let isNew: Bool

    var body: some View {
        NavigationStack {
            Form {
                TextField("课程名称（必填）", text: $course.name)
                TextField("教师", text: $course.teacher)
                TextField("教室", text: $course.room)
                Picker("星期", selection: $course.day) {
                    ForEach(1...7, id: \.self) { Text(weekdayName($0)).tag($0) }
                }
                Picker("开始节", selection: $course.start) {
                    ForEach(1...12, id: \.self) { Text("第\($0)节").tag($0) }
                }
                Picker("结束节", selection: $course.end) {
                    ForEach(1...12, id: \.self) { Text("第\($0)节").tag($0) }
                }
                Section("颜色") {
                    HStack(spacing: 10) {
                        ForEach(0..<Palette.colors.count, id: \.self) { i in
                            Circle().fill(Palette.color(i))
                                .frame(width: 26, height: 26)
                                .overlay(Circle().stroke(.primary, lineWidth: course.colorIndex == i ? 2 : 0))
                                .onTapGesture { course.colorIndex = i }
                        }
                    }
                }
                if !isNew {
                    Button("删除课程", role: .destructive) {
                        store.courses.removeAll { $0.id == course.id }
                        dismiss()
                    }
                }
            }
            .navigationTitle(isNew ? "添加课程" : "编辑课程")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if isNew {
                            store.courses.append(course)
                        } else if let i = store.courses.firstIndex(where: { $0.id == course.id }) {
                            store.courses[i] = course
                        }
                        dismiss()
                    }
                    .disabled(course.name.trimmed.isEmpty || course.end < course.start)
                }
            }
        }
    }
}