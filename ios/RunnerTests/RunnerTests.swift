import AVFoundation
import Flutter
import UIKit
import XCTest
@testable import Runner

final class RunnerTests: XCTestCase {
  func testAdvertiseDeepLinksAreHandledByTheNativeBridge() throws {
    for value in ["vaaradhi://advertise-with-us", "varadhi://advertise-with-us"] {
      XCTAssertTrue(DeepLinkBridge.isOurs(try XCTUnwrap(URL(string: value))))
    }
    for value in ["vaaradhi://article/example", "vaaradhi://advertise-with-us/other",
                  "vaaradhi://user@advertise-with-us", "app-example://firebaseauth/link"] {
      XCTAssertFalse(DeepLinkBridge.isOurs(try XCTUnwrap(URL(string: value))))
    }
  }

  @MainActor
  func testWatermarkExportsPortraitVideoWithVisibleBranding() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let source = folder.appendingPathComponent("source.mp4")
    let output = folder.appendingPathComponent("branded.mp4")
    let logo = folder.appendingPathComponent("logo.png")
    let image = UIGraphicsImageRenderer(size: CGSize(width: 32, height: 32)).image { _ in
      UIColor.red.setFill()
      UIRectFill(CGRect(x: 0, y: 0, width: 32, height: 32))
    }
    try XCTUnwrap(image.pngData()).write(to: logo)
    try await makePortraitVideo(at: source)

    let bridge = VideoWatermarkBridge(logoPath: logo.path)
    let path: String = try await withCheckedThrowingContinuation { continuation in
      bridge.handle(FlutterMethodCall(methodName: "watermark", arguments: [
        "input": source.path, "output": output.path, "label": "Vaaradhi"
      ])) { result in
        if let path = result as? String {
          continuation.resume(returning: path)
        } else {
          let error = result as? FlutterError
          continuation.resume(throwing: NSError(domain: "WatermarkTest", code: 1,
            userInfo: [NSLocalizedDescriptionKey: error?.message ?? "Export failed"]))
        }
      }
    }
    XCTAssertEqual(path, output.path)
    let asset = AVURLAsset(url: output)
    let tracks = try await asset.loadTracks(withMediaType: .video)
    let track = try XCTUnwrap(tracks.first)
    let size = try await track.load(.naturalSize)
    XCTAssertEqual(size.width, 120, accuracy: 1)
    XCTAssertEqual(size.height, 160, accuracy: 1)
    let generator = AVAssetImageGenerator(asset: asset)
    let frame = try generator.copyCGImage(at: .zero, actualTime: nil)
    var pixels = [UInt8](repeating: 0, count: frame.width * frame.height * 4)
    let hasRedLogo = pixels.withUnsafeMutableBytes { bytes -> Bool in
      guard let context = CGContext(data: bytes.baseAddress, width: frame.width, height: frame.height,
        bitsPerComponent: 8, bytesPerRow: frame.width * 4, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
      context.draw(frame, in: CGRect(x: 0, y: 0, width: CGFloat(frame.width), height: CGFloat(frame.height)))
      let data = bytes.bindMemory(to: UInt8.self)
      return stride(from: 0, to: data.count, by: 4).contains {
        Int(data[$0]) > 80 && Int(data[$0]) > Int(data[$0 + 2]) * 2
      }
    }
    XCTAssertTrue(hasRedLogo, "An all-black source must acquire the red logo during export")
  }

  @MainActor
  func testWatermarkRejectsMissingBrandAsset() {
    let bridge = VideoWatermarkBridge(logoPath: "/missing-logo.png")
    var error: FlutterError?
    bridge.handle(FlutterMethodCall(methodName: "watermark", arguments: [
      "input": "/missing-input.mp4", "output": "/unused-output.mp4"
    ])) { error = $0 as? FlutterError }
    XCTAssertEqual(error?.code, "watermark_arguments")
  }

  private func makePortraitVideo(at url: URL) async throws {
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
      AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 160, AVVideoHeightKey: 120
    ])
    input.transform = CGAffineTransform(rotationAngle: .pi / 2)
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input,
      sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
        kCVPixelBufferWidthKey as String: 160, kCVPixelBufferHeightKey as String: 120])
    writer.add(input)
    guard writer.startWriting() else { throw writer.error! }
    writer.startSession(atSourceTime: .zero)
    for index in 0..<15 {
      while !input.isReadyForMoreMediaData {
        if writer.status == .failed { throw writer.error! }
        try await Task.sleep(nanoseconds: 1_000_000)
      }
      var buffer: CVPixelBuffer?
      let status = CVPixelBufferCreate(kCFAllocatorDefault, 160, 120, kCVPixelFormatType_32ARGB,
        nil, &buffer)
      XCTAssertEqual(status, kCVReturnSuccess)
      let pixelBuffer = try XCTUnwrap(buffer)
      CVPixelBufferLockBaseAddress(pixelBuffer, [])
      if let address = CVPixelBufferGetBaseAddress(pixelBuffer) {
        memset(address, 0, CVPixelBufferGetDataSize(pixelBuffer))
      }
      CVPixelBufferUnlockBaseAddress(pixelBuffer, [])
      guard adaptor.append(pixelBuffer, withPresentationTime: CMTime(value: Int64(index), timescale: 15))
      else { throw writer.error! }
    }
    input.markAsFinished()
    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
      writer.finishWriting { continuation.resume() }
    }
    XCTAssertEqual(writer.status, .completed)
  }
}
