import Foundation
import AVFoundation
import Speech
import UserNotifications

// MARK: - 课堂录音（AVAudioRecorder，录成 m4a 存入 Documents）

final class RecorderManager: NSObject, ObservableObject, AVAudioRecorderDelegate {
    @Published var isRecording = false
    @Published var elapsed: TimeInterval = 0

    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var startDate = Date()
    private(set) var fileURL: URL?

    func requestPermission(_ completion: @escaping (Bool) -> Void) {
        AVAudioSession.sharedInstance().requestRecordPermission { ok in
            DispatchQueue.main.async { completion(ok) }
        }
    }

    func start() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let url = docsURL(UUID().uuidString + ".m4a")
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            let r = try AVAudioRecorder(url: url, settings: settings)
            r.delegate = self
            r.record()
            recorder = r
            fileURL = url
            startDate = Date()
            elapsed = 0
            isRecording = true
            timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                self.elapsed = Date().timeIntervalSince(self.startDate)
            }
        } catch {
            isRecording = false
        }
    }

    /// 停止并返回（音频文件地址, 时长）
    func stop() -> (URL, TimeInterval)? {
        guard let r = recorder, let url = fileURL else { return nil }
        let dur = Date().timeIntervalSince(startDate)
        r.stop()
        timer?.invalidate(); timer = nil
        isRecording = false
        recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return (url, dur)
    }
}

// MARK: - 语音转文字（Speech 框架，对录音文件整体转写）

enum SpeechTranscriber {
    /// 转写完成后在主线程回调；失败或无权限回调空字符串。
    /// 新机型支持设备端识别时优先走设备端，长录音不受服务器时长限制。
    static func transcribe(url: URL, completion: @escaping (String) -> Void) {
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN")),
              recognizer.isAvailable else {
            DispatchQueue.main.async { completion("") }
            return
        }
        SFSpeechRecognizer.requestAuthorization { auth in
            guard auth == .authorized else {
                DispatchQueue.main.async { completion("") }
                return
            }
            let request = SFSpeechURLRecognitionRequest(url: url)
            if recognizer.supportsOnDeviceRecognition {
                request.requiresOnDeviceRecognition = true
            }
            recognizer.recognitionTask(with: request) { result, error in
                if let result = result, result.isFinal {
                    DispatchQueue.main.async { completion(result.bestTranscription.formattedString) }
                } else if error != nil {
                    DispatchQueue.main.async { completion("") }
                }
            }
        }
    }
}

// MARK: - 录音回放

final class AudioPlayer: ObservableObject {
    @Published var playing = false
    private var player: AVAudioPlayer?

    func toggle(url: URL) {
        if playing {
            player?.pause()
            playing = false
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            if player == nil || player?.url != url {
                player = try AVAudioPlayer(contentsOf: url)
            }
            player?.play()
            playing = true
        } catch {
            playing = false
        }
    }

    func stop() {
        player?.stop()
        playing = false
    }
}

// MARK: - 本地通知（锁屏 / 退出应用也能响）

enum NotificationManager {
    static func requestAuth() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func schedule(_ r: ReminderItem) {
        let content = UNMutableNotificationContent()
        content.title = "⏰ 日程提醒"
        content.body = r.title
        content.sound = .default
        let cal = Calendar.current
        let comps: DateComponents
        switch r.repeatMode {
        case "daily":
            comps = cal.dateComponents([.hour, .minute], from: r.date)
        case "weekly":
            comps = cal.dateComponents([.weekday, .hour, .minute], from: r.date)
        default:
            comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: r.date)
        }
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: r.repeatMode != "none")
        let request = UNNotificationRequest(identifier: r.id.uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func cancel(_ id: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }
}