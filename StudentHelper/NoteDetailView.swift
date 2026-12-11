import SwiftUI

struct NoteDetailView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let noteID: UUID

    @StateObject private var player = AudioPlayer()
    @State private var newPoint = ""
    @State private var transcribing = false
    @State private var showOrganized = false
    @State private var organizedText = ""

    private var note: LectureNote? { store.notes.first { $0.id == noteID } }

    var body: some View {
        NavigationStack {
            if let n = note {
                Form {
                    Section("基本信息") {
                        TextField("标题", text: bind(\.title))
                        TextField("所属课程（可留空）", text: bind(\.course))
                        Text("创建于 " + n.createdAt.formatted(date: .abbreviated, time: .shortened)
                             + (n.duration > 0 ? " · 录音时长 " + fmtDur(n.duration) : ""))
                            .font(.caption).foregroundStyle(.secondary)
                        if let file = n.audioFileName {
                            Button {
                                player.toggle(url: docsURL(file))
                            } label: {
                                Label(player.playing ? "暂停播放" : "播放课堂录音",
                                      systemImage: player.playing ? "pause.circle.fill" : "play.circle.fill")
                            }
                        }
                    }

                    Section("课堂要点") {
                        ForEach(Array(n.points.enumerated()), id: \.offset) { _, p in
                            Text("◆ " + p)
                        }
                        .onDelete { idx in
                            store.mutateNote(noteID) { $0.points.remove(atOffsets: idx) }
                        }
                        HStack {
                            TextField("记一条要点", text: $newPoint)
                                .onSubmit(addPoint)
                            Button("添加", action: addPoint)
                                .disabled(newPoint.trimmed.isEmpty)
                        }
                    }

                    Section("转写 / 课堂文字稿（可编辑）") {
                        TextEditor(text: bind(\.transcript))
                            .frame(minHeight: 160)
                        if let file = n.audioFileName {
                            Button {
                                retranscribe(file)
                            } label: {
                                Label(transcribing ? "转写中…" : "重新语音转文字",
                                      systemImage: "text.viewfinder")
                            }
                            .disabled(transcribing)
                        }
                    }

                    Section {
                        Button {
                            organizedText = organize(n)
                            showOrganized = true
                        } label: {
                            Label("整理成结构化笔记", systemImage: "sparkles")
                        }
                        Button("删除笔记", role: .destructive) {
                            player.stop()
                            store.deleteNote(n)
                            dismiss()
                        }
                    }
                }
                .navigationTitle("笔记详情")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完成") { player.stop(); dismiss() }
                    }
                }
                .sheet(isPresented: $showOrganized) {
                    OrganizedView(text: organizedText)
                }
            } else {
                Text("笔记已删除").foregroundStyle(.secondary)
            }
        }
    }

    private func bind(_ kp: WritableKeyPath<LectureNote, String>) -> Binding<String> {
        Binding(
            get: { note?[keyPath: kp] ?? "" },
            set: { v in store.mutateNote(noteID) { $0[keyPath: kp] = v } }
        )
    }

    private func addPoint() {
        let v = newPoint.trimmed
        guard !v.isEmpty else { return }
        store.mutateNote(noteID) { $0.points.append(v) }
        newPoint = ""
    }

    private func retranscribe(_ file: String) {
        transcribing = true
        SpeechTranscriber.transcribe(url: docsURL(file)) { text in
            transcribing = false
            guard !text.isEmpty else { return }
            store.mutateNote(noteID) { n in
                n.transcript = n.transcript.isEmpty ? text : n.transcript + "\n" + text
            }
        }
    }

    /// 生成结构化整理稿（要点 + 分段文字稿 + 课后待办）
    private func organize(_ n: LectureNote) -> String {
        var out = "# \(n.title)\n\n"
        out += "- 课程：\(n.course.isEmpty ? "未填写" : n.course)\n"
        out += "- 时间：\(n.createdAt.formatted(date: .abbreviated, time: .shortened))\n"
        if n.duration > 0 { out += "- 录音时长：\(fmtDur(n.duration))\n" }
        out += "\n## 一、课堂要点\n\n"
        out += n.points.isEmpty ? "（暂未记录要点）"
            : n.points.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        out += "\n\n## 二、课堂文字稿\n\n"
        if n.transcript.trimmed.isEmpty {
            out += "（无转写内容，可手动补充）"
        } else {
            // 按句切分，每 3 句合成一段
            var sentences: [String] = []
            var current = ""
            for ch in n.transcript {
                current.append(ch)
                if "。！？!?；;".contains(ch) {
                    sentences.append(current.trimmed); current = ""
                }
            }
            if !current.trimmed.isEmpty { sentences.append(current.trimmed) }
            var paras: [String] = []
            stride(from: 0, to: sentences.count, by: 3).forEach { i in
                paras.append(sentences[i..<min(i + 3, sentences.count)].joined())
            }
            out += paras.joined(separator: "\n\n")
        }
        out += "\n\n## 三、课后待办\n\n- [ ] 复习本节要点\n- [ ] 补充疑问并向老师请教\n"
        return out
    }
}

struct OrganizedView: View {
    @Environment(\.dismiss) private var dismiss
    let text: String

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(text)
                    .font(.system(.body, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .textSelection(.enabled)
            }
            .navigationTitle("整理稿预览")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: text) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
    }
}