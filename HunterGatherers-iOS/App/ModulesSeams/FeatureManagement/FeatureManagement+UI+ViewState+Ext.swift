import Foundation
import Combine
import ReluxFeatureManagement

extension FeatureManagement.UI.ViewState {
	var huntergatherersFeatures: AnyPublisher<[FeatureManagement.Business.Model.HunterGatherersFeature], Never> {
		self.$enabledFeatures
			.map { features in
				features
					.compactMap { FeatureManagement.Business.Model.HunterGatherersFeature(rawValue: $0) }
			}
			.eraseToAnyPublisher()
	}
	
	func check(expression: FeatureManagement.Business.Model.FeatureComposite) -> Bool {
		expression.check(against: enabledFeatures)
	}
}
