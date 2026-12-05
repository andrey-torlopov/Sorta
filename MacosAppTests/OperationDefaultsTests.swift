import XCTest
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
@testable import MacosApp

@MainActor
final class OperationDefaultsTests: XCTestCase {
    func testNewOperationsRequireExplicitOptInToDateChanges() {
        let sorting = SortPhotosViewModel()
        XCTAssertFalse(sorting.isFixMetadata)
        XCTAssertFalse(sorting.isSetCustomDate)
        XCTAssertTrue(sorting.isRenameFileWithDateFormat)
        XCTAssertTrue(sorting.isCreateFolderStruct)
        XCTAssertFalse(FixDateViewModel().isSetCustomDate)
    }

    func testSortingKeepsOriginalAndChangesOutputDatesOnlyAfterOptIn() async throws {
        let root = try temporaryFolder()
        let input = root.appendingPathComponent("Исходные фото")
        try FileManager.default.createDirectory(at: input, withIntermediateDirectories: true)
        let source = try writePNG(in: input)
        let originalData = try Data(contentsOf: source)
        let originalDates = try dates(of: source)

        for optIn in [false, true] {
            let output = root.appendingPathComponent(optIn ? "Исправить даты" : "Без исправления")
            try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
            let model = SortPhotosViewModel()
            // Leave every default untouched in the first run, including custom date.
            if optIn { model.isFixMetadata = true }
            model.selectSource(input)
            await model.selectTarget(output)
            await model.work()

            XCTAssertEqual(model.session.status, .succeeded)
            let result = try onlyPNG(in: output)
            XCTAssertEqual(try Data(contentsOf: source), originalData)
            XCTAssertEqual(try Data(contentsOf: result), originalData)
            let sourceDates = try dates(of: source)
            XCTAssertEqual(sourceDates.creation, originalDates.creation)
            XCTAssertEqual(sourceDates.modification, originalDates.modification)
            let resultDates = try dates(of: result)
            if optIn {
                XCTAssertLessThan(resultDates.modification, originalDates.modification,
                                  "Explicit correction must use the older embedded capture date")
                XCTAssertEqual(resultDates.creation, resultDates.modification)
            } else {
                XCTAssertEqual(resultDates.modification, originalDates.modification,
                               "Default sorting must not normalize the output's file dates")
            }
        }
    }

    func testSortingWithoutFolderStructureKeepsOriginalAndWritesSeparateCopy() async throws {
        let root = try temporaryFolder()
        let input = root.appendingPathComponent("Источник")
        let output = root.appendingPathComponent("Результат")
        try FileManager.default.createDirectory(at: input, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let source = try writePNG(in: input)
        let originalData = try Data(contentsOf: source)
        let originalDates = try dates(of: source)
        let model = SortPhotosViewModel()
        model.isCreateFolderStruct = false
        model.isFixMetadata = true
        model.selectSource(input)
        await model.selectTarget(output)
        await model.work()

        XCTAssertEqual(model.session.status, .succeeded)
        XCTAssertEqual(try Data(contentsOf: source), originalData)
        XCTAssertEqual(try dates(of: source).creation, originalDates.creation)
        XCTAssertEqual(try dates(of: source).modification, originalDates.modification)
        let files = try FileManager.default.contentsOfDirectory(at: input, includingPropertiesForKeys: nil)
        let result = try XCTUnwrap(files.first { $0 != source && $0.pathExtension == "png" })
        XCTAssertEqual(try Data(contentsOf: result), originalData)
        XCTAssertLessThan(try dates(of: result).modification, originalDates.modification)
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: output.path).isEmpty)
    }

    func testDNGConversionKeepsOriginalAfterSuccessfulConversion() async throws {
        let folder = try temporaryFolder()
        let source = folder.appendingPathComponent("Тестовый RAW.dng")
        try SyntheticLinearDNG.write(to: source)
        let originalData = try Data(contentsOf: source)
        let originalDates = try dates(of: source)
        let model = ConvertDNGtoHeicContentViewModel()
        await model.selectFolder(folder)
        await model.runConvert()

        XCTAssertEqual(model.session.status, .succeeded)
        XCTAssertEqual(try Data(contentsOf: source), originalData)
        XCTAssertEqual(try dates(of: source).creation, originalDates.creation)
        XCTAssertEqual(try dates(of: source).modification, originalDates.modification)
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        let converted = try XCTUnwrap(files.first { $0.pathExtension.lowercased() == "heic" })
        let imageSource = try XCTUnwrap(CGImageSourceCreateWithURL(converted as CFURL, nil))
        XCTAssertNotNil(CGImageSourceCreateImageAtIndex(imageSource, 0, nil))
    }

    private func temporaryFolder() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("Sorta-defaults-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: root) }
        return root
    }

    private func writePNG(in folder: URL) throws -> URL {
        let pixels = Data(repeating: 128, count: 32 * 32 * 4)
        let provider = try XCTUnwrap(CGDataProvider(data: pixels as CFData))
        let image = try XCTUnwrap(CGImage(
            width: 32, height: 32, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 128,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        ))
        let file = folder.appendingPathComponent("Проверка фото.png")
        let destination = try XCTUnwrap(CGImageDestinationCreateWithURL(
            file as CFURL, UTType.png.identifier as CFString, 1, nil
        ))
        CGImageDestinationAddImage(destination, image, [
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal: "2021:07:15 12:30:00"]
        ] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        try FileManager.default.setAttributes([
            .creationDate: Date(timeIntervalSince1970: 1_704_067_200),
            .modificationDate: Date(timeIntervalSince1970: 1_735_689_600)
        ], ofItemAtPath: file.path)
        return file
    }

    private func dates(of file: URL) throws -> (creation: Date, modification: Date) {
        let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
        return (try XCTUnwrap(attributes[.creationDate] as? Date),
                try XCTUnwrap(attributes[.modificationDate] as? Date))
    }

    private func onlyPNG(in folder: URL) throws -> URL {
        let enumerator = try XCTUnwrap(FileManager.default.enumerator(
            at: folder, includingPropertiesForKeys: nil
        ))
        let files = enumerator.compactMap { $0 as? URL }.filter { $0.pathExtension == "png" }
        XCTAssertEqual(files.count, 1)
        return try XCTUnwrap(files.first)
    }
}
