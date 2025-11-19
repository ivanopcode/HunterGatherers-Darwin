import Foundation
import ReluxFeatureManagement

extension FeatureManagement.Business.Model {
	enum HunterGatherersFeature: FeatureManagement.Business.Model.Feature.Key, Sendable {
		case debugMenu = "debugMenu"
		case personalAssistant = "personalAssistant"
	}
}

extension FeatureManagement.Business.Model.HunterGatherersFeature {
	var label: String {
		switch self {
			case .debugMenu: return "Debug Menu"
			case .personalAssistant: return "Personal assistant"
		}
	}
}

extension FeatureManagement.Business.Model.HunterGatherersFeature: CaseIterable {}

extension FeatureManagement.Business.Model.HunterGatherersFeature: RawRepresentable {}

extension FeatureManagement.Business.Model.HunterGatherersFeature: ExpressibleByStringLiteral {
	init(stringLiteral value: String) {
		self.init(rawValue: value)!
	}
}

extension FeatureManagement.Business.Model.HunterGatherersFeature: Codable {}
