import Foundation
import UIKit
import Vision

enum VisionOCRService {
    enum OCRError: LocalizedError {
        case invalidImage
        case emptyText

        var errorDescription: String? {
            switch self {
            case .invalidImage: return "无法读取该图片，请重试"
            case .emptyText: return "图片中未识别到文字"
            }
        }
    }

    static func recognizeText(from data: Data) async throws -> String {
        guard let image = UIImage(data: data) else {
            throw OCRError.invalidImage
        }
        return try await recognizeText(from: image)
    }

    static func recognizeText(from image: UIImage) async throws -> String {
        guard let cgImage = normalizedCGImage(from: image) else {
            throw OCRError.invalidImage
        }

        return try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLanguages = ["zh-Hans", "zh-Hant", "en-US"]
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try handler.perform([request])

            let observations = request.results ?? []
            // 按视觉从上到下排序（Vision 坐标系原点在左下角，boundingBox.maxY 越大越靠上）
            let sorted = observations.sorted { lhs, rhs in
                if abs(lhs.boundingBox.midY - rhs.boundingBox.midY) > 0.015 {
                    return lhs.boundingBox.midY > rhs.boundingBox.midY
                }
                return lhs.boundingBox.minX < rhs.boundingBox.minX
            }

            let lines = sorted.compactMap { obs -> String? in
                guard let candidate = obs.topCandidates(1).first else { return nil }
                let text = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
                return text.isEmpty ? nil : text
            }

            let joined = lines.joined(separator: "\n")
            if joined.isEmpty {
                throw OCRError.emptyText
            }
            return joined
        }.value
    }

    private static func normalizedCGImage(from image: UIImage) -> CGImage? {
        if image.imageOrientation == .up, let cg = image.cgImage {
            return cg
        }
        let renderer = UIGraphicsImageRenderer(size: image.size)
        let rendered = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
        return rendered.cgImage
    }
}
