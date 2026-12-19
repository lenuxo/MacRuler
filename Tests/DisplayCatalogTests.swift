import Foundation

@main
struct CatalogTests {
    static func main() {
        let entries = DisplayCatalog.byModel
        precondition(entries.count == 107)
        precondition(entries.values.filter { $0.ppi != nil }.count == 70)
        for (id, panel) in entries {
            precondition(DisplayCatalog.lookup(id, builtIn: false) == nil)
            precondition(panel.widthMM > 240 && panel.widthMM < 380, id)
            if let ppi = panel.ppi {
                let diagonal = hypot(Double(panel.width), Double(panel.height)) / Double(ppi)
                precondition(abs(diagonal - panel.diagonal) < 0.1, id)
            }
        }
        for id in ["MacBookPro3,1", "MacBookPro4,1", "Mac99,99", ""] {
            precondition(DisplayCatalog.lookup(id, builtIn: true) == nil)
        }
        for (id, width) in [("Mac16,8",302.4), ("MacBookPro18,1",345.6),
                            ("Mac17,10",347.2), ("Mac14,2",290.285714),
                            ("Mac17,4",326.571429), ("MacBookAir10,1",286.449339),
                            ("MacBook10,1",258.945133), ("Mac17,5",279.283105)] {
            let panel = DisplayCatalog.lookup(id, builtIn: true)!
            precondition(abs(panel.widthMM - width) < 0.001, id)
        }
        let width = entries["Mac16,8"]!.widthMM
        for points in [1352.0, 1512, 1800, 2056] {
            let step = DisplayCatalog.pointsPerMM(logicalWidth: points, physicalWidth: width)
            precondition(abs(200 * step * 3024 / points - 2000) < 0.00001)
        }
        precondition(DisplayCatalog.pointsPerMM(logicalWidth: 1512, physicalWidth: 0) == 0)
        let legacy = entries["MacBookAir7,2"]!
        precondition(legacy.ppi == nil && abs(legacy.widthMM - 286.47) < 0.1)
        print("Checked \(entries.count) model identifiers and \(DisplayCatalog.profiles.count) profiles.")
    }
}
