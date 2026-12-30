/// Handles planar and interleaved stereo, including packets shorter than one FFT.
final class AudioWindow {
    static let size = 1024
    private var samples = [Float](repeating: 0, count: AudioWindow.size)
    private var cursor = 0

    func consume(_ left: UnsafePointer<Float>, _ right: UnsafePointer<Float>,
                 stride: Int, count: Int, emit: ([Float]) -> Void) {
        for i in 0..<count {
            samples[cursor] = (left[i * stride] + right[i * stride]) * 0.5
            cursor += 1
            if cursor == samples.count {
                emit(samples)
                cursor = 0
            }
        }
    }
}
