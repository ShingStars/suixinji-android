import Foundation
import UIKit

enum ImageSupport {
    /// 与 Android 一致：最长边不超过 2400，JPEG 质量 0.9。
    static func jpegData(
        from data: Data,
        maxDimension: CGFloat = 2400,
        quality: CGFloat = 0.9
    ) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }

        let ratio = min(1, maxDimension / longest)
        let target = CGSize(
            width: max(1, (image.size.width * ratio).rounded()),
            height: max(1, (image.size.height * ratio).rounded())
        )

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}
