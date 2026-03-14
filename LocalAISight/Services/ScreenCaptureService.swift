import Foundation
import ScreenCaptureKit
import CoreGraphics
import AppKit

/// Wraps ScreenCaptureKit to pick a window and capture a single frame.
/// This is the macOS equivalent of the Windows Graphics Capture API used in the C# app.
@MainActor
class ScreenCaptureService: NSObject, ObservableObject {
    @Published var selectedWindow: SCWindow?
    @Published var availableWindows: [SCWindow] = []

    // MARK: - Refresh window list

    func refreshWindows() async {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            // Filter out our own app and windows without titles
            let appBundleID = Bundle.main.bundleIdentifier ?? ""
            availableWindows = content.windows.filter {
                ($0.title?.isEmpty == false) &&
                ($0.owningApplication?.bundleIdentifier != appBundleID)
            }.sorted { ($0.title ?? "") < ($1.title ?? "") }
        } catch {
            availableWindows = []
        }
    }

    // MARK: - Capture single frame → base64 JPEG

    func captureFrame(from window: SCWindow, scaleToMaxDimension: Int = 1024) async throws -> String {
        // Build a filter for just this window
        let filter = SCContentFilter(desktopIndependentWindow: window)

        let config = SCStreamConfiguration()
        config.width  = window.frame.width  > 0 ? Int(window.frame.width)  : 1920
        config.height = window.frame.height > 0 ? Int(window.frame.height) : 1080
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.showsCursor = false

        // Capture a single screenshot using the modern API (macOS 14.0+)
        // Falls back to stream-based approach on earlier OS.
        if #available(macOS 14.0, *) {
            let image = try await SCScreenshotManager.captureImage(
                contentFilter: filter,
                configuration: config
            )
            return try cgImageToBase64JPEG(image, maxDimension: scaleToMaxDimension)
        } else {
            // macOS 12/13: use a one-shot stream
            return try await captureViaStream(filter: filter, config: config, maxDimension: scaleToMaxDimension)
        }
    }

    // MARK: - Stream-based capture (macOS 12/13 fallback)

    private func captureViaStream(
        filter: SCContentFilter,
        config: SCStreamConfiguration,
        maxDimension: Int
    ) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            let handler = FrameHandler(maxDimension: maxDimension, continuation: continuation)
            let stream = SCStream(filter: filter, configuration: config, delegate: nil)
            do {
                try stream.addStreamOutput(handler, type: .screen, sampleHandlerQueue: .global())
                stream.startCapture { error in
                    if let error { continuation.resume(throwing: error) }
                }
                handler.stream = stream
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    // MARK: - CGImage → base64 JPEG

    func cgImageToBase64JPEG(_ cgImage: CGImage, maxDimension: Int) throws -> String {
        return try Self.convertCGImageToBase64JPEG(cgImage, maxDimension: maxDimension)
    }

    /// Nonisolated static helper so it can be called from any context.
    nonisolated static func convertCGImageToBase64JPEG(_ cgImage: CGImage, maxDimension: Int) throws -> String {
        var finalImage = cgImage

        // Scale down if needed
        let maxDim = CGFloat(maxDimension)
        let w = CGFloat(cgImage.width)
        let h = CGFloat(cgImage.height)
        let scale = min(maxDim / w, maxDim / h)

        if scale < 1.0 {
            let newW = Int(w * scale)
            let newH = Int(h * scale)
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            if let ctx = CGContext(
                data: nil, width: newW, height: newH,
                bitsPerComponent: 8, bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) {
                ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: newW, height: newH))
                if let scaled = ctx.makeImage() {
                    finalImage = scaled
                }
            }
        }

        // Encode as JPEG
        let nsImage = NSImage(cgImage: finalImage, size: .zero)
        guard let tiff = nsImage.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let jpegData = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.85])
        else {
            throw CaptureError.encodingFailed
        }
        return jpegData.base64EncodedString()
    }

    enum CaptureError: LocalizedError {
        case encodingFailed
        case noFrameCaptured
        var errorDescription: String? {
            switch self {
            case .encodingFailed: return "Kunde inte koda bilden som JPEG."
            case .noFrameCaptured: return "Ingen bild fångades från fönstret."
            }
        }
    }
}

// MARK: - One-shot stream output handler

private class FrameHandler: NSObject, SCStreamOutput {
    let maxDimension: Int
    let continuation: CheckedContinuation<String, Error>
    var stream: SCStream?
    private var handled = false

    init(maxDimension: Int, continuation: CheckedContinuation<String, Error>) {
        self.maxDimension = maxDimension
        self.continuation = continuation
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard !handled, type == .screen else { return }
        handled = true
        self.stream?.stopCapture()

        guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            continuation.resume(throwing: ScreenCaptureService.CaptureError.noFrameCaptured)
            return
        }

        let ciImage = CIImage(cvPixelBuffer: imageBuffer)
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            continuation.resume(throwing: ScreenCaptureService.CaptureError.noFrameCaptured)
            return
        }

        do {
            let b64 = try ScreenCaptureService.convertCGImageToBase64JPEG(cgImage, maxDimension: maxDimension)
            continuation.resume(returning: b64)
        } catch {
            continuation.resume(throwing: error)
        }
    }
}
