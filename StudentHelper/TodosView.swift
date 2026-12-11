import SwiftUI

struct TodosView: View {
    @EnvironmentObject var store: AppStore
    @State private var newText = ""

    private var openItems: [TodoItem] {
        store.todos.filter { !$0.done }
            .sorted { ($0.star ? 0 : 1, $0.createdAt) < ($1.star ? 0 : 1, $1.createdAt) }
    }
    private var doneItems: [TodoItem] {
        store.todos.filter { $0.done }.sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("不限日期的长期待办，点 ☆ 星标置顶；按日期安排的事去「每日安排」")
                        .font(.caption).foregroundStyle(.secondary)
                    HStack {
                        TextField("添加待办，如：联系导师确认开题时间", text: $newText)
                            .onSubmit(add)
                        Button("添加", action: add)
                            .disabled(newText.trimmed.isEmpty)
                    }
                } header: {
                    HStack {
                        Text("待办事项")
                        Spacer()
                        if !store.todos.isEmpty { Text("共 \(store.todos.count) 项") }
                    }
                }

                Section("未完成（\(openItems.count)）") {
                    if openItems.isEmpty {
                        Text("没有待办 🌿").foregroundStyle(.secondary)
                    }
                    rows(openItems)
                }

                Section {
                    if doneItems.isEmpty {
                        Text("还没有完成的事项").foregroundStyle(.secondary)
                    }
                    rows(doneItems)
                } header: {
                    HStack {
                        Text("已完成")
                        Spacer()
                        if !doneItems.isEmpty {
                            Button("清除") { store.todos.removeAll { $0.done } }
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                }
            }
            .navigationTitle("待办事项")
        }
    }

    @ViewBuilder
    private func rows(_ items: [TodoItem]) -> some View {
        ForEach(items) { t in
            HStack(spacing: 10) {
                Button { mutate(t) { $0.done.toggle() } } label: {
                    Image(systemName: t.done ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(t.done ? .green : .gray)
                        .font(.title3)
                }
                .buttonStyle(.plain)
                Text(t.text)
                    .strikethrough(t.done)
                    .foregroundStyle(t.done ? .secondary : .primary)
                Spacer()
                Button { mutate(t) { $0.star.toggle() } } label: {
                    Image(systemName: t.star ? "star.fill" : "star")
                        .foregroundStyle(t.star ? .orange : .gray)
                }
                .buttonStyle(.plain)
            }
        }
        .onDelete { idx in
            let ids = idx.map { items[$0].id }
            store.todos.removeAll { ids.contains($0.id) }
        }
    }

    private func mutate(_ t: TodoItem, _ f: (inout TodoItem) -> Void) {
        if let i = store.todos.firstIndex(where: { $0.id == t.id }) { f(&store.todos[i]) }
    }

    private func add() {
        let v = newText.trimmed
        guard !v.isEmpty else { return }
        store.todos.append(TodoItem(text: v))
        newText = ""
    }
}