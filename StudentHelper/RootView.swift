import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            DailyView()
                .tabItem { Label("每日安排", systemImage: "checklist") }
            TodosView()
                .tabItem { Label("待办事项", systemImage: "pin.fill") }
            TimetableView()
                .tabItem { Label("课程表", systemImage: "calendar") }
            NotesView()
                .tabItem { Label("录音笔记", systemImage: "mic.fill") }
            RemindersView()
                .tabItem { Label("日程提醒", systemImage: "alarm.fill") }
        }
        .tint(.blue)
    }
}