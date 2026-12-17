import CoreImage
import Foundation

/// Rejects photos that would give an unreliable reading before anything is
/// uploaded, so a bad shot costs neither a scan nor a cloud call.
///
/// Light and framing move the scores more than a week of skin change does,
/// and the whole point of the app is comparing scans over time. The limits
/// are deliberately loose: they catch a clearly bad shot, not a slightly
/// imperfect one.
enum PhotoQuality {
    /// Face box width as a fraction of the photo width. The guide oval is
    /// about 60% of the frame; below this the face is a few hundred pixels.
    static let minFaceWidth = 0.2
    /// Head turn or tilt, in radians (about 29 degrees).
    static let maxAngle = 0.5
    /// Mean face brightness, 0 (black) to 1 (white).
    static let minBrightness = 0.18
    static let maxBrightness = 0.92

    /// The localized message key for the first problem found, or nil when
    /// the photo is usable. A missing angle (older Vision revisions) is
    /// treated as straight.
    static func issue(faceWidth: Double, yaw: Double?, roll: Double?, brightness: Double?) -> String? {
        if faceWidth < minFaceWidth { return "analysis_error_too_far" }
        if abs(yaw ?? 0) > maxAngle || abs(roll ?? 0) > maxAngle { return "analysis_error_angle" }
        if let brightness {
            if brightness < minBrightness { return "analysis_error_too_dark" }
            if brightness > maxBrightness { return "analysis_error_too_bright" }
        }
        return nil
    }

    /// Mean brightness of an image (Rec. 709 luma of the average colour),
    /// or nil when Core Image cannot read it.
    static func brightness(of image: CGImage, context: CIContext = CIContext()) -> Double? {
        let input = CIImage(cgImage: image)
        guard let filter = CIFilter(name: "CIAreaAverage", parameters: [
            kCIInputImageKey: input,
            kCIInputExtentKey: CIVector(cgRect: input.extent)
        ]), let output = filter.outputImage else { return nil }

        var pixel = [UInt8](repeating: 0, count: 4)
        context.render(output, toBitmap: &pixel, rowBytes: 4,
                       bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                       format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
        let (r, g, b) = (Double(pixel[0]), Double(pixel[1]), Double(pixel[2]))
        return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255
    }
}
