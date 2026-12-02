import AVFoundation
import PhononCoreML

/// Push-to-talk speech recognition, fully on-device: mic → 16 kHz mono → Phonon-2 (Core ML, Neural Engine).
/// The mic runs only while recording. All model work happens on one serial queue, so a transcription
/// requested while the model is still loading simply waits for it.
final class Voice {
    enum State: Equatable { case loading, ready, failed(String) }
    private(set) var state = State.loading { didSet { onChange?() } }
    private(set) var recording = false
    private(set) var pending = 0                      // transcriptions in flight
    var onChange: (() -> Void)?

    private let queue = DispatchQueue(label: "codepad.voice", qos: .userInitiated)
    private var transcriber: Transcriber?             // queue-confined
    private let engine = AVAudioEngine()
    private var converter: AVAudioConverter?
    private let lock = NSLock()
    private var samples: [Float] = []
    private static let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!

    static var micAllowed: Bool { AVCaptureDevice.authorizationStatus(for: .audio) == .authorized }
    static func requestMic(_ done: @escaping (Bool) -> Void) {
        AVCaptureDevice.requestAccess(for: .audio) { ok in DispatchQueue.main.async { done(ok) } }
    }

    /// Loads Phonon-2 from the app bundle. The first launch on a Mac prepares it for the Neural Engine (~1 min).
    func load() {
        guard let url = Bundle.main.url(forResource: "Phonon-2", withExtension: nil) else { state = .failed("Voice model missing from the app"); return }
        queue.async {
            var o = Transcriber.Options()
            o.eagerFunctions = [15]          // covers utterances up to 15 s; longer ones load in the background
            o.backgroundLoad = true
            do {
                self.transcriber = try Transcriber(bundle: url, options: o)
                DispatchQueue.main.async { self.state = .ready }
            } catch { DispatchQueue.main.async { self.state = .failed(error.localizedDescription) } }
        }
    }

    #if SIMULATE
    var injected: [Float]?                             // test-only: stands in for the microphone
    #endif

    @discardableResult func start() -> Bool {
        guard !recording else { return true }
        #if SIMULATE
        if injected != nil { recording = true; return true }
        #endif
        guard Self.micAllowed else { return false }
        lock.lock(); samples.removeAll(keepingCapacity: true); lock.unlock()
        let input = engine.inputNode, inFormat = input.outputFormat(forBus: 0)
        guard inFormat.sampleRate > 0, let conv = AVAudioConverter(from: inFormat, to: Self.format) else { return false }
        converter = conv
        input.installTap(onBus: 0, bufferSize: 2048, format: inFormat) { [weak self] buffer, _ in self?.append(buffer) }
        do { try engine.start() } catch { input.removeTap(onBus: 0); return false }
        recording = true
        warmUp()
        return true
    }

    /// The Neural Engine powers down when idle, so the first transcription after a quiet spell is slow.
    /// Wake it with a throwaway second of silence while the user is still talking.
    private func warmUp() {
        guard pending == 0 else { return }
        queue.async { _ = try? self.transcriber?.transcribe([Float](repeating: 0, count: 16000)) }
    }

    private func append(_ buffer: AVAudioPCMBuffer) {
        guard let conv = converter,
              let out = AVAudioPCMBuffer(pcmFormat: Self.format, frameCapacity: AVAudioFrameCount(Double(buffer.frameLength) * 16000 / buffer.format.sampleRate) + 64)
        else { return }
        var fed = false
        conv.convert(to: out, error: nil) { _, status in
            if fed { status.pointee = .noDataNow; return nil }
            fed = true; status.pointee = .haveData; return buffer
        }
        guard let data = out.floatChannelData else { return }
        lock.lock(); samples.append(contentsOf: UnsafeBufferPointer(start: data[0], count: Int(out.frameLength))); lock.unlock()
    }

    /// Stops the mic and returns what was recorded.
    func stop() -> [Float] {
        guard recording else { return [] }
        recording = false
        #if SIMULATE
        if let i = injected { return i }
        #endif
        engine.inputNode.removeTap(onBus: 0); engine.stop()
        lock.lock(); defer { samples.removeAll(); lock.unlock() }
        return samples
    }
    func cancel() { _ = stop() }

    func transcribe(_ audio: [Float], done: @escaping (Result<String, Error>) -> Void) {
        guard audio.count >= 4000 else { done(.success("")); return }       // < 0.25 s: nothing said
        pending += 1
        queue.async {
            let result = Result { () throws -> String in
                guard let t = self.transcriber else { throw NSError(domain: "CodePad", code: 2, userInfo: [NSLocalizedDescriptionKey: "Voice model unavailable"]) }
                return try t.transcribe(audio).text.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            DispatchQueue.main.async { self.pending -= 1; done(result) }
        }
    }
}
