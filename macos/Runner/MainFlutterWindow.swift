import Cocoa
import FlutterMacOS
import Vision

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let ocrChannel = FlutterMethodChannel(
      name: "docuoffline/ocr",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    ocrChannel.setMethodCallHandler { call, result in
      guard call.method == "recognizeImage" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let args = call.arguments as? [String: Any],
        let path = args["path"] as? String,
        !path.isEmpty
      else {
        result(
          FlutterError(
            code: "INVALID_ARGS",
            message: "Expected non-empty 'path' argument.",
            details: nil
          )
        )
        return
      }
      Self.recognizeText(atPath: path, result: result)
    }

    super.awakeFromNib()
  }

  private static func recognizeText(
    atPath path: String,
    result: @escaping FlutterResult
  ) {
    guard #available(macOS 10.15, *) else {
      result(
        FlutterError(
          code: "UNSUPPORTED_OS",
          message: "Apple Vision text recognition requires macOS 10.15 or later.",
          details: nil
        )
      )
      return
    }

    DispatchQueue.global(qos: .userInitiated).async {
      let fileUrl = URL(fileURLWithPath: path)
      let request = VNRecognizeTextRequest()
      request.recognitionLevel = .accurate
      request.usesLanguageCorrection = true
      request.minimumTextHeight = 0.012

      let handler = VNImageRequestHandler(url: fileUrl, options: [:])
      do {
        try handler.perform([request])
      } catch {
        DispatchQueue.main.async {
          result(
            FlutterError(
              code: "OCR_ERROR",
              message: error.localizedDescription,
              details: nil
            )
          )
        }
        return
      }

      let observations = request.results ?? []
      // Vision coordinates have origin at bottom-left: larger maxY is higher on the page.
      let sorted = observations.sorted { lhs, rhs in
        let lBox = lhs.boundingBox
        let rBox = rhs.boundingBox
        let lineTolerance = min(lBox.height, rBox.height) * 0.5
        if abs(lBox.midY - rBox.midY) <= lineTolerance {
          return lBox.minX < rBox.minX
        }
        return lBox.maxY > rBox.maxY
      }

      let lines: [String] = sorted.compactMap { observation in
        guard let candidate = observation.topCandidates(1).first else {
          return nil
        }
        let trimmed = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
      }

      DispatchQueue.main.async {
        result(lines)
      }
    }
  }
}
