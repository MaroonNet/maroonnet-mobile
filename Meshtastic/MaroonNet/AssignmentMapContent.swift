//
//  AssignmentMapContent.swift
//  MaroonNet Field
//
//  MaroonNet: how search assignments appear on Meshtastic's map. Every sector the phone
//  has received is drawn; the current assignment in maroon on top, the others as grey
//  dashed outlines. A banner says whether the searcher is inside the current one.
//

import CoreLocation
import MapKit
import SwiftUI
import UIKit

/// Builds the map overlays for the assignments the phone holds.
@MainActor
enum AssignmentMapContent {
	/// MaroonNet maroon: the current assignment.
	static let maroon = UIColor(red: 0.50, green: 0.0, blue: 0.13, alpha: 1)
	/// Every other sector: reference sectors, and earlier assignments.
	static let otherGrey = UIColor.systemGray

	/// Overlays already built, by id. Meshtastic's map redraws an overlay whenever it gets a new
	/// object for it, so the same object is handed back until that sector or its role changes.
	private static var cache: [String: ClusterMapOverlay] = [:]

	/// Every assignment in `store`. The others first, as thin grey dashed outlines; the current
	/// one last, so it is drawn on top, as a thick maroon outline with a light maroon fill.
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
				strokeUIColor: maroon,
				fillUIColor: maroon.withAlphaComponent(0.15),
				lineWidth: 3
			)
			: ClusterMapOverlayStyle(
				strokeUIColor: otherGrey,
				fillUIColor: otherGrey.withAlphaComponent(0.05),
				lineWidth: 1.5,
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
