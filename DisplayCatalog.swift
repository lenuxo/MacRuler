import Foundation

struct DisplayProfile {
    let name: String
    let width: Int
    let height: Int
    let ppi: Int?
    let diagonal: Double
    let models: [String]

    init(_ family: String, _ diagonal: Double, _ width: Int, _ height: Int,
         _ ppi: Int?, _ identifiers: String) {
        self.name = "\(family) \(diagonal)″"
        self.diagonal = diagonal
        self.width = width
        self.height = height
        self.ppi = ppi
        self.models = identifiers.split(separator: " ").map(String.init)
    }

    var widthMM: Double {
        if let ppi { return Double(width) * 25.4 / Double(ppi) }
        // Older Apple specifications only give a nominal diagonal and aspect ratio.
        return diagonal * 25.4 * Double(width) / hypot(Double(width), Double(height))
    }
}

enum DisplayCatalog {
    static func lookup(_ identifier: String, builtIn: Bool) -> DisplayProfile? {
        builtIn ? byModel[identifier] : nil
    }

    static func pointsPerMM(logicalWidth: Double, physicalWidth: Double) -> Double {
        guard physicalWidth.isFinite, physicalWidth > 0 else { return 0 }
        return logicalWidth / physicalWidth
    }

    static let byModel = Dictionary(uniqueKeysWithValues: profiles.flatMap { profile in
        profile.models.map { ($0, profile) }
    })

    // Source links and model identifier exceptions are listed in docs/displays.md.
    static let profiles: [DisplayProfile] = [
        .init("MacBook Pro", 14.2, 3024, 1964, 254,
              "MacBookPro18,3 MacBookPro18,4 Mac14,5 Mac14,9 Mac15,3 Mac15,6 Mac15,8 Mac15,10 Mac16,1 Mac16,6 Mac16,8 Mac17,2 Mac17,7 Mac17,9 Mac18,1"),
        .init("MacBook Pro", 16.2, 3456, 2234, 254,
              "MacBookPro18,1 MacBookPro18,2 Mac14,6 Mac14,10 Mac15,7 Mac15,9 Mac15,11 Mac16,5 Mac16,7 Mac17,6 Mac17,8"),
        .init("MacBook Pro", 14.2, 3024, 1986, 254,
              "Mac17,11 Mac17,13"),
        .init("MacBook Pro", 16.3, 3472, 2266, 254,
              "Mac17,10 Mac17,12"),
        .init("MacBook Pro", 13.3, 2560, 1600, 227,
              "MacBookPro10,2 MacBookPro11,1 MacBookPro12,1 MacBookPro13,1 MacBookPro13,2 MacBookPro14,1 MacBookPro14,2 MacBookPro15,2 MacBookPro15,4 MacBookPro16,2 MacBookPro16,3 MacBookPro17,1 Mac14,7"),
        .init("MacBook Pro", 15.4, 2880, 1800, 220,
              "MacBookPro10,1 MacBookPro11,2 MacBookPro11,3 MacBookPro11,4 MacBookPro11,5 MacBookPro13,3 MacBookPro14,3 MacBookPro15,1 MacBookPro15,3"),
        .init("MacBook Pro", 16, 3072, 1920, 226,
              "MacBookPro16,1 MacBookPro16,4"),
        .init("MacBook Air", 13.6, 2560, 1664, 224,
              "Mac14,2 Mac15,12 Mac16,12 Mac17,3"),
        .init("MacBook Air", 15.3, 2880, 1864, 224,
              "Mac14,15 Mac15,13 Mac16,13 Mac17,4"),
        .init("MacBook Air", 13.3, 2560, 1600, 227,
              "MacBookAir8,1 MacBookAir8,2 MacBookAir9,1 MacBookAir10,1"),
        .init("MacBook Neo", 13, 2408, 1506, 219,
              "Mac17,5"),
        .init("MacBook", 12, 2304, 1440, 226,
              "MacBook8,1 MacBook9,1 MacBook10,1"),
        .init("MacBook Air", 11.6, 1366, 768, nil,
              "MacBookAir3,1 MacBookAir4,1 MacBookAir5,1 MacBookAir6,1 MacBookAir7,1"),
        .init("MacBook Air", 13.3, 1440, 900, nil,
              "MacBookAir3,2 MacBookAir4,2 MacBookAir5,2 MacBookAir6,2 MacBookAir7,2"),
        .init("MacBook Air", 13.3, 1280, 800, nil,
              "MacBookAir1,1 MacBookAir2,1"),
        .init("MacBook", 13.3, 1280, 800, nil,
              "MacBook1,1 MacBook2,1 MacBook3,1 MacBook4,1 MacBook5,1 MacBook5,2 MacBook6,1 MacBook7,1"),
        .init("MacBook Pro", 13.3, 1280, 800, nil,
              "MacBookPro5,5 MacBookPro7,1 MacBookPro8,1 MacBookPro9,2"),
        .init("MacBook Pro", 15.4, 1440, 900, nil,
              "MacBookPro1,1 MacBookPro2,2 MacBookPro5,1 MacBookPro5,3 MacBookPro5,4 MacBookPro6,2 MacBookPro8,2 MacBookPro9,1"),
        .init("MacBook Pro", 17, 1680, 1050, nil,
              "MacBookPro1,2 MacBookPro2,1"),
        .init("MacBook Pro", 17, 1920, 1200, nil,
              "MacBookPro5,2 MacBookPro6,1 MacBookPro8,3"),
    ]
}
