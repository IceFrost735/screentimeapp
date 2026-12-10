import UIKit

/// Beg photos on disk, keyed by id. Bundled photos use the "asset:" prefix and never travel over the network.
@MainActor
final class PhotoStore {
    nonisolated static let assetPrefix = "asset:"
    nonisolated static let sampleRobotID = "asset:SampleRobot"

    private let directory: URL
    private var cache: [String: UIImage] = [:]

    init(folder: String) {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        directory = base.appendingPathComponent(folder, isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func image(for id: String) -> UIImage? {
        if let cached = cache[id] { return cached }
        let image: UIImage?
        if id.hasPrefix(Self.assetPrefix) {
            image = UIImage(named: String(id.dropFirst(Self.assetPrefix.count)))
        } else if let data = data(for: id) {
            image = UIImage(data: data)
        } else {
            image = nil
        }
        if let image { cache[id] = image }
        return image
    }

    func data(for id: String) -> Data? {
        guard !id.hasPrefix(Self.assetPrefix) else { return nil }
        return try? Data(contentsOf: url(for: id))
    }

    func has(_ id: String) -> Bool {
        id.hasPrefix(Self.assetPrefix) || FileManager.default.fileExists(atPath: url(for: id).path)
    }

    func save(_ jpeg: Data, id: String) {
        guard !id.hasPrefix(Self.assetPrefix), !id.contains("/") else { return }
        try? jpeg.write(to: url(for: id), options: .atomic)
        cache[id] = nil
    }

    func removeAll() {
        cache.removeAll()
        try? FileManager.default.removeItem(at: directory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private func url(for id: String) -> URL {
        directory.appendingPathComponent(id).appendingPathExtension("jpg")
    }

    /// Shrinks a picked photo so it crosses the network quickly (≈200–400 KB).
    nonisolated static func preparedJPEG(from data: Data, maxDimension: CGFloat = 1600) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let size = image.size
        let scale = min(1, maxDimension / max(size.width, size.height))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: 0.72)
    }
}
