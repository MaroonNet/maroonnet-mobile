//
//  AssignmentMapContent.swift
//  MaroonNet Field
//
//  MaroonNet: how search sectors appear on Meshtastic's map. Every sector the phone has
//  received is drawn with a light fill so it is easy to pick out: the current assignment in
//  green on top, every other sector in red. A banner says whether the searcher is inside the
//  current one.
//

import CoreLocation
import MapKit
import SwiftUI
import UIKit

/// Builds the map overlays for the assignments the phone holds.
@MainActor
enum AssignmentMapContent {
	/// The current assignment.
	static let assignedColor = UIColor.systemGreen
	/// Every other sector: reference sectors, and earlier assignments.
	static let otherColor = UIColor.systemRed

	/// Overlays already built, by id. Meshtastic's map redraws an overlay whenever it gets a new
	/// object for it, so the same object is handed back until that sector or its role changes.
	private static var cache: [String: ClusterMapOverlay] = [:]

	/// Every sector in `store`. The others first, in red: a dashed outline (so they differ by
	/// shape too, not only by colour) and a light red fill. The current assignment last, so it is
	/// drawn on top: a thick green outline and a light green fill.
	static func overlays(in store: AssignmentStore) -> [ClusterMapOverlay] {
		let current = store.current
		let others = store.assignments.values
			.filter { $0.id != current?.id }
			.sorted { $0.id < $1.id }
		var result = others.map { overlay(for: $0, isCurrent: false) }
		if let current {
			result.append(overlay(for: current, isCurrent: true))
		}
		let shown = Set(result.map(\.id))
		cache = cache.filter { shown.contains(AnyHashable($0.key)) }
		return result
	}

	private static func overlay(for assignment: Assignment, isCurrent: Bool) -> ClusterMapOverlay {
		let role = isCurrent ? "current" : "other"
		let key = "maroonnet-assignment-\(assignment.id)-\(assignment.receivedAt.timeIntervalSince1970)-\(role)"
		if let cached = cache[key] {
			return cached
		}
		var corners = assignment.corners
		let polygon = MKPolygon(coordinates: &corners, count: corners.count)
		let style = isCurrent
			? ClusterMapOverlayStyle(
				strokeUIColor: assignedColor,
				fillUIColor: assignedColor.withAlphaComponent(0.25),
				lineWidth: 3
			)
			: ClusterMapOverlayStyle(
				strokeUIColor: otherColor,
				fillUIColor: otherColor.withAlphaComponent(0.15),
				lineWidth: 2,
				lineDash: [6, 4]
			)
		let overlay = ClusterMapOverlay(id: key, overlay: polygon, style: style)
		cache[key] = overlay
		return overlay
	}
}

/// The Inside / Outside banner at the top of the map while there is an assignment.
struct AssignmentBanner: View {
	@ObservedObject private var locations = LocationsHandler.shared
	private let store = AssignmentStore.shared

	var body: some View {
		if let assignment = store.current {
			let position = locations.locationsArray.last?.coordinate ?? LocationsHandler.currentLocation
			HStack(spacing: 8) {
				Image(systemName: "square.dashed")
				Text(assignment.name)
					.fontWeight(.semibold)
				if let position {
					let inside = assignment.contains(position)
					Text(inside ? "INSIDE" : "OUTSIDE")
						.fontWeight(.bold)
						.foregroundStyle(inside ? Color.green : Color.orange)
				} else {
					Text("Waiting for your position")
						.foregroundStyle(.secondary)
				}
			}
			.font(.callout)
			.padding(.horizontal, 14)
			.padding(.vertical, 8)
			.background(.thinMaterial, in: Capsule())
		}
	}
}
