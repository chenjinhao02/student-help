import SwiftUI

struct NotesView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var recorder = RecorderManager()
    @State private var detailNote: LectureNote?
    @State private var transcribingID: UUID?
    @State private var hint = "点击开始课堂录音，停止后自动语音转文字"

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 10) {
                        Button(action: toggle) {
                            Circle()
                                .fill(recorder.isRecording ? Color.red : Color.orange)
                                .frame(width: 84, height: 84)
                                .overlay(
                                    Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill")
                                        .font(.system(size: 30))
                                        .foregroundStyle(.white)
                                )
                                .shadow(color: (recorder.isRecording ? Color.red : Color.orange).opacity(0.35),
                                        radius: 10, y: 4)
                        }
                        .buttonStyle(.plain)
                        Text(recorder.isRecording ? fmtDur(recorder.elapsed) : "00:00")
                            .font(.system(size: 26, weight: .bold, design: .monospaced))
                        Text(recorder.isRecording ? "录音中…点击方块停止并保存" : hint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }

                Section("我的笔记（\(store.notes.count)）") {
                    if store.notes.isEmpty {
                        Text("还没有笔记，上课时点上方按钮开始录音").foregroundStyle(.secondary)
                    }
                    ForEach(store.notes) { n in
                        Button { detailNote = n } label: {
                            HStack(spacing: 10) {
                                Image(systemName: n.audioFileName == nil ? "doc.text" : "waveform")
                                    .foregroundStyle(.orange)
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(n.title).foregroundStyle(.primary)
                                    HStack(spacing: 6) {
                                        Text(n.createdAt.formatted(date: .numeric, time: .shortened))
                                        if n.duration > 0 { Text("时长 " + fmtDur(n.duration)) }
                                        if !n.course.isEmpty { Text(n.course).foregroundStyle(.blue) }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                                if transcribingID == n.id {
                                    Spacer()
                                    ProgressView()
                                }
                            }
                        }
                    }
                    .onDelete { idx in
                        idx.map { store.notes[$0] }.forEach { store.deleteNote($0) }
                    }
                }
            }
            .navigationTitle("录音笔记")
            .sheet(item: $detailNote) { n in
                NoteDetailView(noteID: n.id)
            }
        }
    }

    private func toggle() {
        if recorder.isRecording {
            guard let (url, dur) = recorder.stop() else { return }
            let f = DateFormatter(); f.dateFormat = "M月d日 HH:mm"
            let note = LectureNote(title: "课堂录音 " + f.string(from: Date()),
                                   duration: dur,
                                   audioFileName: url.lastPathComponent)
            store.notes.insert(note, at: 0)
            detailNote = note
            startTranscribe(noteID: note.id, url: url)
        } else {
            recorder.requestPermission { ok in
                if ok {
                    recorder.start()
                } else {
                    hint = "麦克风权限被拒绝，请到 设置 → 学生助手 中开启"
                }
            }
        }
    }

    private func startTranscribe(noteID: UUID, url: URL) {
        transcribingID = noteID
        hint = "已保存，正在转写上一段录音…"
        SpeechTranscriber.transcribe(url: url) { text in
            transcribingID = nil
            hint = text.isEmpty
                ? "转写不可用（检查语音识别权限/网络），可在笔记里手动整理"
                : "点击开始课堂录音，停止后自动语音转文字"
            guard !text.isEmpty else { return }
            store.mutateNote(noteID) { n in
                n.transcript = n.transcript.isEmpty ? text : n.transcript + "\n" + text
            }
        }
    }
}