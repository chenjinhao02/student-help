import SwiftUI
import Combine

// MARK: - 数据模型

struct Course: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var teacher: String = ""
    var room: String = ""
    var day: Int = 1          // 1 = 周一 ... 7 = 周日
    var start: Int = 1        // 开始节次 1...12
    var end: Int = 2          // 结束节次
    var colorIndex: Int = 0
}

struct DailyTask: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: String          // yyyy-MM-dd
    var time: String = ""     // HH:mm，可空
    var text: String
    var done: Bool = false
}

struct ReminderItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var date: Date
    var repeatMode: String = "none"   // none / daily / weekly
}

struct TodoItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var done: Bool = false
    var star: Bool = false
    var createdAt = Date()
}

struct LectureNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var course: String = ""
    var createdAt = Date()
    var duration: TimeInterval = 0
    var transcript: String = ""
    var points: [String] = []
    var audioFileName: String? = nil
}

// MARK: - 全局数据存储（JSON 持久化到 Documents 目录）

final class AppStore: ObservableObject {
    @Published var courses: [Course] = []          { didSet { save(courses, "courses") } }
    @Published var tasks: [DailyTask] = []         { didSet { save(tasks, "tasks") } }
    @Published var reminders: [ReminderItem] = []  { didSet { save(reminders, "reminders") } }
    @Published var todos: [TodoItem] = []          { didSet { save(todos, "todos") } }
    @Published var notes: [LectureNote] = []       { didSet { save(notes, "notes") } }

    static let periodTimes = ["08:00","08:55","10:00","10:55","14:00","14:55",
                              "16:00","16:55","19:00","19:55","20:50","21:45"]

    init() {
        courses   = load([Course].self, "courses") ?? []
        tasks     = load([DailyTask].self, "tasks") ?? []
        reminders = load([ReminderItem].self, "reminders") ?? []
        todos     = load([TodoItem].self, "todos") ?? []
        notes     = load([LectureNote].self, "notes") ?? []
        // 重新注册全部提醒，保证重装 / 重启后通知仍然有效
        reminders.forEach { NotificationManager.schedule($0) }
    }

    func mutateNote(_ id: UUID, _ transform: (inout LectureNote) -> Void) {
        guard let i = notes.firstIndex(where: { $0.id == id }) else { return }
        var n = notes[i]
        transform(&n)
        notes[i] = n
    }

    func deleteNote(_ note: LectureNote) {
        if let file = note.audioFileName {
            try? FileManager.default.removeItem(at: docsURL(file))
        }
        notes.removeAll { $0.id == note.id }
    }

    // MARK: 持久化

    private func fileURL(_ name: String) -> URL { docsURL(name + ".json") }

    private func save<T: Encodable>(_ value: T, _ name: String) {
        try? JSONEncoder().encode(value).write(to: fileURL(name), options: .atomic)
    }

    private func load<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        guard let data = try? Data(contentsOf: fileURL(name)) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

// MARK: - 颜色

enum Palette {
    static let colors: [Color] = [.blue, .cyan, .green, .orange, .purple, .pink, .teal, .gray]
    static func color(_ i: Int) -> Color { colors[abs(i) % colors.count] }
}