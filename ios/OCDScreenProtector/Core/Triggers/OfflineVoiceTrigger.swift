import AVFoundation
import Speech
import UIKit

enum VoiceTriggerStatus: Equatable {
    case idle
    case requestingPermission
    case listening(onDevice: Bool)
    case permissionDenied
    case unavailable
}

/// 端侧离线语音口令触发器（基于苹果原生 `SFSpeechRecognizer`，零联网、零额外包体）。
/// 仅当用户主动选择「离线语音口令」时才申请麦克风与语音识别权限。
/// - 切换轮廓/纯黑口令：切换 / 黑屏 / 纯黑 / 轮廓 / 线条 / 隐藏 / 显示
/// - 退出贴膜口令：退出 / 结束 / 关闭
@MainActor
final class OfflineVoiceTrigger {
    private let audioEngine = AVAudioEngine()
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    private var isRunning = false
    private var lastProcessedTextLength = 0
    private var lastTriggerTime: TimeInterval = 0
    private var restartWorkItem: DispatchWorkItem?

    private var onToggle: (() -> Void)?
    private var onExit: (() -> Void)?
    private var onStatusChange: ((VoiceTriggerStatus) -> Void)?

    private let toggleKeywords = ["切换", "黑屏", "纯黑", "轮廓", "线条", "隐藏", "显示"]
    private let exitKeywords = ["退出", "结束", "关闭"]

    func start(
        onToggle: @escaping () -> Void,
        onExit: @escaping () -> Void,
        onStatusChange: @escaping (VoiceTriggerStatus) -> Void
    ) {
        stop()
        self.isRunning = true
        self.onToggle = onToggle
        self.onExit = onExit
        self.onStatusChange = onStatusChange

        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
            ?? SFSpeechRecognizer()
        guard let recognizer, recognizer.isAvailable else {
            isRunning = false
            onStatusChange(.unavailable)
            return
        }
        self.speechRecognizer = recognizer

        onStatusChange(.requestingPermission)
        requestPermissionsIfNeeded { [weak self] granted in
            guard let self, self.isRunning else { return }
            if granted {
                self.beginRecognitionSession()
            } else {
                self.isRunning = false
                self.onStatusChange?(.permissionDenied)
            }
        }
    }

    func stop() {
        isRunning = false
        restartWorkItem?.cancel()
        restartWorkItem = nil
        teardownEngineAndTask()
        onToggle = nil
        onExit = nil
        onStatusChange?(.idle)
        onStatusChange = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    private func requestPermissionsIfNeeded(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { speechStatus in
            guard speechStatus == .authorized else {
                Task { @MainActor in completion(false) }
                return
            }
            AVAudioSession.sharedInstance().requestRecordPermission { micGranted in
                Task { @MainActor in completion(micGranted) }
            }
        }
    }

    private func beginRecognitionSession() {
        guard isRunning, let recognizer = speechRecognizer, recognizer.isAvailable else { return }
        teardownEngineAndTask()
        lastProcessedTextLength = 0

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowBluetooth])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            onStatusChange?(.unavailable)
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        let useOnDevice = recognizer.supportsOnDeviceRecognition
        request.requiresOnDeviceRecognition = useOnDevice
        if #available(iOS 16.0, *) {
            request.addsPunctuation = false
        }
        self.recognitionRequest = request

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak request] buffer, _ in
            request?.append(buffer)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            teardownEngineAndTask()
            onStatusChange?(.unavailable)
            return
        }

        onStatusChange?(.listening(onDevice: useOnDevice))

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self, self.isRunning else { return }

                if let result {
                    let fullText = result.bestTranscription.formattedString
                    self.handleTranscription(fullText)
                    if result.isFinal {
                        self.scheduleSessionRestart()
                    }
                } else if error != nil {
                    // 苹果连续语音识别约 60 秒会自动超时中断，这里静默无缝续接
                    self.scheduleSessionRestart()
                }
            }
        }
    }

    private func handleTranscription(_ fullText: String) {
        let count = fullText.count
        let delta: String
        if count >= lastProcessedTextLength {
            let startIdx = fullText.index(fullText.startIndex, offsetBy: lastProcessedTextLength)
            delta = String(fullText[startIdx...])
        } else {
            delta = fullText
        }
        lastProcessedTextLength = count

        guard !delta.isEmpty else { return }
        let now = CACurrentMediaTime()
        guard now - lastTriggerTime > 0.85 else { return }

        if exitKeywords.contains(where: { delta.contains($0) }) {
            lastTriggerTime = now
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            onExit?()
            return
        }

        if toggleKeywords.contains(where: { delta.contains($0) }) {
            lastTriggerTime = now
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
            onToggle?()
        }
    }

    private func scheduleSessionRestart() {
        guard isRunning else { return }
        restartWorkItem?.cancel()
        teardownEngineAndTask()
        let item = DispatchWorkItem { [weak self] in
            guard let self, self.isRunning else { return }
            self.beginRecognitionSession()
        }
        restartWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: item)
    }

    private func teardownEngineAndTask() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)
    }
}
