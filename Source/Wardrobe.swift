import AppKit

enum Outfit: String, CaseIterable {
    case frost, star, rose, pearl, moth, plum, peach, swan, amber

    static let collection: [Outfit] = [.plum, .peach, .swan, .amber]

    var shortHem: Bool { self == .plum || self == .peach || self == .swan }

    // Measured offset between the left and right expression columns.
    var closedShift: CGFloat {
        switch self {
        case .star: return 24
        case .swan: return 31
        default: return 0
        }
    }

    var needsLid: Bool { self == .star || self == .plum || self == .swan }

    init(saved: String?) {
        self = saved.flatMap(Outfit.init(rawValue:)) ?? .frost
    }

    var title: String {
        switch self {
        case .frost: return L("月白流霜", "Moon Frost")
        case .star: return L("星夜礼服", "Starry Night")
        case .rose: return L("绯月蔷薇", "Crimson Rose")
        case .pearl: return L("碧海珠汐", "Ocean Pearl")
        case .moth: return L("夜蝶幻纱", "Night Butterfly")
        case .plum: return L("墨梅绮夜", "Midnight Plum")
        case .peach: return L("桃雾绸梦", "Peach Satin")
        case .swan: return L("蓝缎侍宴", "Blue Satin")
        case .amber: return L("琥珀铃舞", "Amber Dancer")
        }
    }

    private static let thumbnails: [Outfit: NSImage] = {
        var result = [Outfit: NSImage]()
        for outfit in allCases {
            let name = outfit == .frost ? "Body" : outfit.rawValue.capitalized + "1"
            let rows = outfit == .frost ? 2 : 3
            let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                           kCGImageSourceThumbnailMaxPixelSize: 96 * rows] as CFDictionary
            guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
                  let src = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let thumb = CGImageSourceCreateThumbnailAtIndex(src, 0, options),
                  let first = thumb.cropping(to: CGRect(x: 0, y: 0, width: thumb.width / 2,
                                                         height: thumb.height / rows)) else { continue }
            result[outfit] = NSImage(cgImage: first, size: NSSize(width: 44, height: 44))
        }
        return result
    }()

    static func preview(_ outfit: Outfit) -> NSImage? { thumbnails[outfit] }

    // Each cell spans 627 design units, independent of sprite resolution.
    var eyes: [CGRect] {
        let centers: [(Int, Int)]
        switch self {
        case .frost: centers = [(300, 88), (326, 83)]
        case .rose:  centers = [(289, 93), (318, 89)]
        case .pearl: centers = [(293, 90), (320, 83)]
        case .moth:  centers = [(296, 88), (324, 83)]
        case .star:  centers = [(302, 101), (330, 95)]
        case .plum:  centers = [(298, 89), (327, 83)]
        case .peach: centers = [(303, 94), (332, 89)]
        case .swan:  centers = [(307, 96), (336, 91)]
        case .amber: centers = [(298, 96), (327, 90)]
        }
        return centers.map { CGRect(x: $0.0 - 8, y: $0.1 - 5, width: 16, height: 11) }
    }
}

struct Drawings {
    let outfit: Outfit
    let body: [Picture]
    private static let dragon = sheet("Parts", columns: 2, rows: 2)
    var parts: [Picture] { Self.dragon }

    // Atlas order is explicit so an action never has to select an outfit.
    private static let poses: [[Pose]] = [
        [.stand, .smile, .wink, .blink, .wave, .yawn],
        [.read, .type, .cast, .sleep, .blush, .aloof, .perch, .stretch, .air],
        [.tea, .flower, .kitten, .fan, .letter, .lyre, .cushion, .oracle, .gala]
    ]

    init(_ outfit: Outfit = .frost) {
        self.outfit = outfit
        if outfit == .frost {
            var art = ["Body","Activities","Gestures","Season","Jasmine","Ritual"]
                .flatMap { Self.sheet($0, columns: 2, rows: 2) }
            art[Pose.gala.rawValue] = Self.sheet("Wish", columns: 1, rows: 1)[0]
            body = art
        } else {
            var art = [Pose: Picture]()
            for (i, order) in Self.poses.enumerated() {
                let name = outfit.rawValue.capitalized + String(i + 1)
                let frames = Self.sheet(name, columns: i == 0 ? 2 : 3, rows: 3)
                precondition(frames.count == order.count)
                for (pose, image) in zip(order, frames) { art[pose] = image }
            }
            body = Pose.allCases.map { art[$0]! }
        }
    }

    private static func sheet(_ name: String, columns: Int, rows: Int) -> [Picture] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            fatalError("Cannot load artwork \(name)")
        }
        let w = image.width, h = image.height
        // Individual gutters protect raised hands, horn tips and trains.
        let cuts: [[Int]]
        switch name {
        case "Gestures": cuts = [[0,610,h], [0,610,h]]
        case "Season": cuts = [[0,616,h], [0,620,h]]
        case "Plum2": cuts = [[0,418,834,h], [0,416,833,h], [0,415,832,h]]
        case "Plum3": cuts = [[0,415,852,h], [0,415,835,h], [0,414,835,h]]
        case "Peach2": cuts = [[0,418,836,h], [0,412,836,h], [0,414,830,h]]
        case "Peach3": cuts = [[0,418,836,h], [0,418,833,h], [0,415,832,h]]
        case "Swan2": cuts = [[0,418,836,h], [0,414,833,h], [0,416,836,h]]
        case "Swan3": cuts = [[0,414,836,h], [0,418,832,h], [0,415,832,h]]
        case "Amber2": cuts = [[0,418,828,h], [0,412,827,h], [0,418,836,h]]
        case "Amber3": cuts = [[0,418,836,h], [0,418,831,h], [0,418,831,h]]
        case "Star2": cuts = [[0,418,820,h], [0,397,813,h], [0,397,814,h]]
        case "Star3": cuts = [[0,418,836,h], [0,418,831,h], [0,418,831,h]]
        case "Rose2": cuts = [[0,418,836,h], [0,412,832,h], [0,412,829,h]]
        case "Rose3": cuts = [[0,414,836,h], [0,414,828,h], [0,415,828,h]]
        case "Pearl2": cuts = [[0,418,836,h], [0,407,828,h], [0,411,836,h]]
        case "Pearl3": cuts = [[0,418,836,h], [0,418,828,h], [0,413,828,h]]
        case "Moth2": cuts = [[0,418,830,h], [0,412,826,h], [0,411,828,h]]
        case "Moth3": cuts = [[0,415,836,h], [0,414,830,h], [0,416,832,h]]
        default: cuts = Array(repeating: (0...rows).map { $0 * h / rows }, count: columns)
        }
        let edges = name == "Pearl3" ? [0,438,819,w] :
            (0...columns).map { (w * $0 + columns / 2) / columns }
        return (0..<(columns * rows)).map { i in
            let col = i % columns, row = i / columns
            let top = cuts[col][row], bottom = cuts[col][row + 1]
            let left = edges[col], right = edges[col+1]
            let rect = CGRect(x: left, y: top, width: right - left, height: bottom - top)
            return Picture(image.cropping(to: rect)!)
        }
    }
}
