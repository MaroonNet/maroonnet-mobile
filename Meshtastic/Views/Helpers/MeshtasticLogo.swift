//
//  MeshtasticLogo.swift
//  Meshtastic
//
//  Copyright(c) Garth Vander Houwen 10/6/22.
//
import SwiftUI

struct MeshtasticLogo: View {

	@Environment(\.colorScheme) private var colorScheme

	// MaroonNet: the top-left logo on every tab is the MaroonNet mark (asset "maroonnet-logo":
	// maroon in light mode, white in dark mode). It is never swapped for event/edition artwork.
	// Tapping it still opens Settings > About.
	var body: some View {
		Link(destination: URL(string: "meshtastic:///settings/about")!) {
			standardLogo
		}
	}

	@ViewBuilder
	private var standardLogo: some View {
		#if targetEnvironment(macCatalyst)
			VStack {
				if #available(iOS 26.0, macOS 26.0, *) {
					Image("maroonnet-logo")
						.resizable()
						.foregroundColor(.accentColor)
						.scaledToFit()
				} else {
					Image("maroonnet-logo")
						.resizable()
						.foregroundColor(.accentColor)
						.scaledToFit()
				}
			}
			.padding(.bottom, 5)
			.padding(.top, 5)
		#else
		if #available(iOS 26.0, macOS 26.0, *) {
			VStack {
				Image("maroonnet-logo")
					.resizable()
					.scaledToFit()
			}
		} else {
			VStack {
				Image("maroonnet-logo")
					.resizable()
					.scaledToFit()
			}
			.padding(.bottom, 5)
		}
		#endif
	}
}

#Preview {
	MeshtasticLogo()
		.frame(width: 200, height: 44)
}
