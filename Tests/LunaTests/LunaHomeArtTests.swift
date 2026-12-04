import AppKit
import Metal
import XCTest
@testable import Search

@MainActor
final class LunaHomeArtTests: XCTestCase {
    func testArtPresetsRenderDistinctImages() throws {
        guard MTLCreateSystemDefaultDevice() != nil else {
            throw XCTSkip("No Metal device available on this runner")
        }
        let themes: [HomeTheme] = [.artDaylight, .artSunrise, .artSunset, .artGoldenHour, .artNight, .artBlueNight, .artPurpleNight, .artMist]
        var renders = Set<Data>()
        for theme in themes {
            let image = try XCTUnwrap(LunaHomeArt.image(theme, size: CGSize(width: 160, height: 100), scale: 1))
            XCTAssertEqual(image.size, CGSize(width: 160, height: 100))
            renders.insert(try XCTUnwrap(image.tiffRepresentation))
        }
        XCTAssertEqual(renders.count, themes.count)
    }
}
