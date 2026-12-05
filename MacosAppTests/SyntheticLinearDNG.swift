import Foundation

/// A genuine, uncompressed 16-bit LinearRaw DNG, generated without camera photographs
/// or external libraries. No rendered preview is embedded: decoding requires the raw IFD.
/// Tag definitions: Adobe DNG Specification 1.7.1.0, chapters 3–4.
/// https://helpx.adobe.com/content/dam/help/en/photoshop/pdf/DNG_Spec_1_7_1_0.pdf
enum SyntheticLinearDNG {
    static let size = 256
    static let captureDate = "2021:07:15 12:30:00"

    private struct Entry {
        let tag: UInt16
        let type: UInt16
        let count: UInt32
        let payload: Data
    }

    static func write(to url: URL) throws {
        var entries: [Entry] = []
        func shorts(_ tag: UInt16, _ values: [UInt16]) {
            entries.append(Entry(tag: tag, type: 3, count: UInt32(values.count), payload: littleEndian(values)))
        }
        func longs(_ tag: UInt16, _ values: [UInt32]) {
            entries.append(Entry(tag: tag, type: 4, count: UInt32(values.count), payload: littleEndian(values)))
        }
        func ascii(_ tag: UInt16, _ value: String) {
            let data = Data(value.utf8) + Data([0])
            entries.append(Entry(tag: tag, type: 2, count: UInt32(data.count), payload: data))
        }
        func rationals(_ tag: UInt16, _ values: [UInt32]) {
            entries.append(Entry(tag: tag, type: 5, count: UInt32(values.count / 2), payload: littleEndian(values)))
        }

        longs(254, [0]) // NewSubfileType: the original raw image, not a preview.
        longs(256, [UInt32(size)])
        longs(257, [UInt32(size)])
        shorts(258, [16, 16, 16])
        shorts(259, [1]) // Uncompressed.
        shorts(262, [34892]) // LinearRaw; deliberately not ordinary RGB TIFF.
        ascii(271, "Sorta")
        ascii(272, "Synthetic Linear RAW")
        longs(273, [0]) // Strip offset is patched after the metadata layout.
        shorts(274, [1]) // Required orientation.
        shorts(277, [3])
        longs(278, [UInt32(size)])
        longs(279, [UInt32(size * size * 6)])
        shorts(284, [1]) // Interleaved channels.
        shorts(339, [1, 1, 1]) // Unsigned integer samples.
        longs(34665, [0]) // EXIF IFD offset, patched below.
        entries.append(Entry(tag: 50706, type: 1, count: 4, payload: Data([1, 4, 0, 0])))
        entries.append(Entry(tag: 50707, type: 1, count: 4, payload: Data([1, 1, 0, 0])))
        ascii(50708, "Sorta Synthetic Linear RAW")
        shorts(50713, [1, 1]) // BlackLevelRepeatDim.
        shorts(50714, [0, 0, 0])
        longs(50717, [65535, 65535, 65535])
        rationals(50718, [1, 1, 1, 1]) // DefaultScale.
        longs(50719, [0, 0])
        longs(50720, [UInt32(size), UInt32(size)])
        // Identity XYZ-to-native matrix: this synthetic sensor records XYZ components.
        let matrix: [Int32] = [1, 1, 0, 1, 0, 1, 0, 1, 1, 1, 0, 1, 0, 1, 0, 1, 1, 1]
        entries.append(Entry(tag: 50721, type: 10, count: 9, payload: littleEndian(matrix)))
        rationals(50728, [9642, 10000, 1, 1, 8251, 10000]) // D50 AsShotNeutral.
        shorts(50778, [23]) // D50 calibration illuminant.
        longs(50829, [0, 0, UInt32(size), UInt32(size)])
        entries.sort { $0.tag < $1.tag }

        let metadataStart = 8 + 2 + entries.count * 12 + 4
        var metadata = Data()
        var fields: [Data] = []
        for entry in entries {
            if entry.payload.count > 4 {
                fields.append(littleEndian([UInt32(metadataStart + metadata.count)]))
                metadata.append(entry.payload)
                if !metadata.count.isMultiple(of: 2) { metadata.append(0) }
            } else {
                fields.append(entry.payload + Data(repeating: 0, count: 4 - entry.payload.count))
            }
        }

        let exifOffset = UInt32(metadataStart + metadata.count)
        let date = Data(captureDate.utf8) + Data([0])
        metadata.append(littleEndian([UInt16(1), 36867, 2])) // One ASCII DateTimeOriginal entry.
        metadata.append(littleEndian([UInt32(date.count), exifOffset + 18, 0]))
        metadata.append(date)
        let stripOffset = UInt32(metadataStart + metadata.count)

        var data = Data([0x49, 0x49]) // Little-endian classic TIFF container.
        data.append(littleEndian([UInt16(42)]))
        data.append(littleEndian([UInt32(8)]))
        data.append(littleEndian([UInt16(entries.count)]))
        for (index, entry) in entries.enumerated() {
            data.append(littleEndian([entry.tag, entry.type]))
            data.append(littleEndian([entry.count]))
            switch entry.tag {
            case 273: data.append(littleEndian([stripOffset]))
            case 34665: data.append(littleEndian([exifOffset]))
            default: data.append(fields[index])
            }
        }
        data.append(littleEndian([UInt32(0)])) // No next IFD or embedded thumbnail.
        data.append(metadata)
        for y in 0..<size {
            for x in 0..<size {
                // A smooth neutral gradient in linear XYZ/D50, far below saturation.
                let luminance = UInt32(4000 + (x + y) * 90)
                let pixel = [UInt16(luminance * 9642 / 10000), UInt16(luminance), UInt16(luminance * 8251 / 10000)]
                data.append(littleEndian(pixel))
            }
        }
        try data.write(to: url)
    }

    private static func littleEndian<T: FixedWidthInteger>(_ values: [T]) -> Data {
        values.reduce(into: Data()) { data, value in
            var value = value.littleEndian
            withUnsafeBytes(of: &value) { data.append(contentsOf: $0) }
        }
    }
}
