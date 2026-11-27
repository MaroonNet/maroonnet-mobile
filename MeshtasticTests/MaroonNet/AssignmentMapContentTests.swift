//
//  AssignmentMapContentTests.swift
//  MaroonNet Field
//
//  MaroonNet: checks which sectors the map draws and how the current one stands out.
//

import Testing
import CoreLocation
import Foundation
@testable import Meshtastic

@MainActor
@Suite("MaroonNet assignment map content")
struct AssignmentMapContentTests {

	private func triangle(id: Int, name: String, latitude: Double, assigned: Bool = true) -> Assignment {
		Assignment(id: id, name: name, corners: [
			CLLocationCoordinate2D(latitude: latitude, longitude: -105.00),
			CLLocationCoordinate2D(latitude: latitude, longitude: -104.99),
			CLLocationCoordinate2D(latitude: latitude + 0.01, longitude: -104.99),
		], receivedAt: Date(), isAssigned: assigned)
	}

	@Test("No assignments: nothing is drawn")
	func empty() {
		#expect(AssignmentMapContent.overlays(in: AssignmentStore()).isEmpty)
	}

	@Test("Every received sector is drawn; the current one last, in maroon")
	func allSectorsCurrentOnTop() {
		let store = AssignmentStore()
		store.receive(triangle(id: 1, name: "S1", latitude: 39.70))
		store.receive(triangle(id: 6, name: "S6", latitude: 39.72))
		let overlays = AssignmentMapContent.overlays(in: store)
		#expect(overlays.count == 2)
		let current = overlays.last
		#expect(current?.style.strokeUIColor == AssignmentMapContent.maroon)
		#expect(current?.style.lineWidth == 3)
		#expect(current?.style.lineDash == nil)
		#expect(overlays.first?.style.strokeUIColor == AssignmentMapContent.otherGrey)
		#expect(overlays.first?.style.lineDash != nil)
	}

	@Test("A reference sector stays grey even when it arrives last")
	func referenceStaysGrey() {
		let store = AssignmentStore()
		store.receive(triangle(id: 1, name: "S1", latitude: 39.70))
		store.receive(triangle(id: 2, name: "S2", latitude: 39.72, assigned: false))
		let overlays = AssignmentMapContent.overlays(in: store)
		#expect(overlays.count == 2)
		#expect(overlays.last?.style.strokeUIColor == AssignmentMapContent.maroon)
		#expect(overlays.first?.style.strokeUIColor == AssignmentMapContent.otherGrey)
	}

	@Test("When a new assignment arrives, the old one turns grey")
	func previousTurnsGrey() {
		let store = AssignmentStore()
		store.receive(triangle(id: 1, name: "S1", latitude: 39.70))
		let before = AssignmentMapContent.overlays(in: store)
		#expect(before.last?.style.strokeUIColor == AssignmentMapContent.maroon)
		store.receive(triangle(id: 6, name: "S6", latitude: 39.72))
		let after = AssignmentMapContent.overlays(in: store)
		#expect(after.first?.style.strokeUIColor == AssignmentMapContent.otherGrey)
		#expect(after.first?.id != before.last?.id)
	}
}
