import Foundation
import Observation

@MainActor
@Observable
public final class AppSettings {
    private enum Keys {
        static let trafficLightsEnabled = "classic.trafficLights.enabled"
        static let launchpadColumns = "classic.launchpad.columns"
        static let launchpadRows = "classic.launchpad.rows"
        static let showButtonGlyphsAlways = "classic.trafficLights.alwaysShowGlyphs"
    }

    private let defaults: UserDefaults

    public var isTrafficLightsEnabled: Bool {
        didSet { defaults.set(isTrafficLightsEnabled, forKey: Keys.trafficLightsEnabled) }
    }

    public var launchpadColumns: Int {
        didSet { defaults.set(launchpadColumns, forKey: Keys.launchpadColumns) }
    }

    public var launchpadRows: Int {
        didSet { defaults.set(launchpadRows, forKey: Keys.launchpadRows) }
    }

    public var showButtonGlyphsAlways: Bool {
        didSet { defaults.set(showButtonGlyphsAlways, forKey: Keys.showButtonGlyphsAlways) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if defaults.object(forKey: Keys.trafficLightsEnabled) == nil {
            self.isTrafficLightsEnabled = true
        } else {
            self.isTrafficLightsEnabled = defaults.bool(forKey: Keys.trafficLightsEnabled)
        }
        let savedCols = defaults.integer(forKey: Keys.launchpadColumns)
        self.launchpadColumns = savedCols > 0 ? savedCols : 7
        let savedRows = defaults.integer(forKey: Keys.launchpadRows)
        self.launchpadRows = savedRows > 0 ? savedRows : 5
        self.showButtonGlyphsAlways = defaults.bool(forKey: Keys.showButtonGlyphsAlways)
    }
}
