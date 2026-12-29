import Foundation
import XCTest
@testable import videre

final class PhotoDiscoveryTests: XCTestCase {
    func testFolderDiscoveryFiltersAndUsesNaturalFilenameOrder() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        for name in ["photo10.png", "photo2.JPG", ".hidden.png", "notes.txt"] {
            try Data().write(to: folder.appendingPathComponent(name))
        }
        let nested = folder.appendingPathComponent("directory.jpg", isDirectory: true)
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        try Data().write(to: nested.appendingPathComponent("nested.png"))

        XCTAssertEqual(try discoverPhotos(in: folder).map(\.lastPathComponent), ["photo2.JPG", "photo10.png"])
    }

    func testEmptyFolderReturnsNoPhotos() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        XCTAssertTrue(try discoverPhotos(in: folder).isEmpty)
    }

    func testMissingFolderReportsFailure() {
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        XCTAssertThrowsError(try discoverPhotos(in: missing))
    }
}
