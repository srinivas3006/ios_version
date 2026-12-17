import AVFoundation
import Flutter
import UIKit

/// Exports a branded MP4 before Dart saves it with the Photos plugin.
final class VideoWatermarkBridge: NSObject, FlutterPlugin {
  private let logoPath: String
  private var isExporting = false

  init(logoPath: String) {
    self.logoPath = logoPath
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.vaaradhi.vaaradhi/video_watermark", binaryMessenger: registrar.messenger())
    let asset = registrar.lookupKey(forAsset: "assets/images/logo.png")
    let instance = VideoWatermarkBridge(logoPath: Bundle.main.path(forResource: asset, ofType: nil) ?? "")
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "watermark" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard !isExporting else {
      result(FlutterError(code: "watermark_busy", message: "A video export is already running", details: nil))
      return
    }
    guard let args = call.arguments as? [String: Any],
      let input = args["input"] as? String, let output = args["output"] as? String,
      let logo = UIImage(contentsOfFile: logoPath)
    else {
      result(FlutterError(code: "watermark_arguments", message: "Video paths or brand image missing", details: nil))
      return
    }
    let inputURL = URL(fileURLWithPath: input).standardizedFileURL.resolvingSymlinksInPath()
    let outputURL = URL(fileURLWithPath: output).standardizedFileURL.resolvingSymlinksInPath()
    let sandbox = URL(fileURLWithPath: NSHomeDirectory()).resolvingSymlinksInPath().path + "/"
    guard inputURL.path.hasPrefix(sandbox), outputURL.path.hasPrefix(sandbox),
      inputURL != outputURL, !FileManager.default.fileExists(atPath: outputURL.path)
    else {
      result(FlutterError(code: "watermark_path", message: "Export requires distinct local app files", details: nil))
      return
    }
    let label = (args["label"] as? String) ?? "Vaaradhi"
    isExporting = true
    Task { @MainActor in
      defer { self.isExporting = false }
      do {
        let asset = AVURLAsset(url: inputURL)
        guard let video = try await asset.loadTracks(withMediaType: .video).first else {
          throw ExportError.noVideo
        }
        let duration = try await asset.load(.duration)
        guard duration.isNumeric, CMTimeCompare(duration, .zero) > 0 else {
          throw ExportError.noVideo
        }
        let naturalSize = try await video.load(.naturalSize)
        let orientation = try await video.load(.preferredTransform)
        let orientedRect = CGRect(origin: .zero, size: naturalSize).applying(orientation)
        let size = CGSize(width: abs(orientedRect.width), height: abs(orientedRect.height))
        guard size.width >= 2, size.height >= 2 else { throw ExportError.noVideo }
        let composition = AVMutableComposition()
        guard let videoTrack = composition.addMutableTrack(
          withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
        else { throw ExportError.noVideo }
        let range = CMTimeRange(start: .zero, duration: duration)
        try videoTrack.insertTimeRange(range, of: video, at: .zero)
        for audio in try await asset.loadTracks(withMediaType: .audio) {
          guard let track = composition.addMutableTrack(
            withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
          else { continue }
          let audioRange = try await audio.load(.timeRange)
          let clipped = CMTimeRangeGetIntersection(range, otherRange: audioRange)
          if CMTimeCompare(clipped.duration, .zero) > 0 {
            try track.insertTimeRange(clipped, of: audio, at: clipped.start)
          }
        }
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = range
        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: videoTrack)
        let normalized = orientation.concatenating(CGAffineTransform(
          translationX: -orientedRect.minX, y: -orientedRect.minY))
        layerInstruction.setTransform(normalized, at: .zero)
        instruction.layerInstructions = [layerInstruction]
        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = size
        videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
        videoComposition.instructions = [instruction]

        let parent = CALayer()
        parent.frame = CGRect(origin: .zero, size: size)
        let videoLayer = CALayer()
        videoLayer.frame = parent.bounds
        parent.addSublayer(videoLayer)
        let badge = self.makeBadge(logo: logo, label: label, videoSize: size)
        let overlay = CALayer()
        let margin = max(8, size.width * 0.025)
        overlay.frame = CGRect(x: margin, y: margin, width: badge.size.width, height: badge.size.height)
        overlay.contents = badge.cgImage
        overlay.contentsGravity = .resizeAspect
        parent.addSublayer(overlay)
        videoComposition.animationTool = AVVideoCompositionCoreAnimationTool(
          postProcessingAsVideoLayer: videoLayer, in: parent)
        guard let exporter = AVAssetExportSession(
          asset: composition, presetName: AVAssetExportPresetHighestQuality),
          exporter.supportedFileTypes.contains(.mp4)
        else { throw ExportError.unavailable }
        exporter.outputURL = outputURL
        exporter.outputFileType = .mp4
        exporter.shouldOptimizeForNetworkUse = true
        exporter.videoComposition = videoComposition
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
          exporter.exportAsynchronously { continuation.resume() }
        }
        guard exporter.status == .completed else {
          throw exporter.error ?? ExportError.unavailable
        }
        result(outputURL.path)
      } catch {
        // Never hand an unbranded input back as a successful export.
        try? FileManager.default.removeItem(at: outputURL)
        result(FlutterError(code: "watermark_failed", message: error.localizedDescription, details: nil))
      }
    }
  }

  private func makeBadge(logo: UIImage, label: String, videoSize: CGSize) -> UIImage {
    let height = max(24, min(videoSize.width, videoSize.height) * 0.07)
    let padding = height * 0.15
    let font = UIFont.boldSystemFont(ofSize: height * 0.43)
    let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.white]
    let textSize = (label as NSString).size(withAttributes: attributes)
    let width = min(videoSize.width * 0.9, height + textSize.width + padding * 3)
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { _ in
      UIColor.black.withAlphaComponent(0.78).setFill()
      UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: width, height: height), cornerRadius: height * 0.18).fill()
      let logoRect = CGRect(x: padding, y: padding, width: height - padding * 2, height: height - padding * 2)
      UIColor.white.setFill()
      UIBezierPath(roundedRect: logoRect, cornerRadius: padding).fill()
      logo.draw(in: logoRect.insetBy(dx: padding * 0.3, dy: padding * 0.3))
      (label as NSString).draw(in: CGRect(x: height, y: (height - textSize.height) / 2,
        width: max(0, width - height - padding), height: textSize.height), withAttributes: attributes)
    }
  }

  private enum ExportError: LocalizedError {
    case noVideo, unavailable
    var errorDescription: String? {
      switch self {
      case .noVideo: return "The selected file has no playable video"
      case .unavailable: return "This video could not be exported as a branded MP4"
      }
    }
  }
}
