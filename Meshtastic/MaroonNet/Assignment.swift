//
//  Assignment.swift
//  MaroonNet Field
//
//  MaroonNet: a search sector from the command post, and the store that keeps every sector
//  the phone has received and which one is the searcher's assignment. The packet decoder
//  puts sectors in; the map and the Inside / Outside banner read them out.
//

import CoreLocation
import Foundation
import Observation

/// One search sector: an area given as 3 to 24 corner points, in order around the edge.
/// `isAssigned` is true when it is this searcher's assignment (packet type 1), false when it
/// is another team's sector sent for reference (packet type 2, record v1.4).
struct Assignment: Identifiable {
	let id: Int
	let name: String
	let corners: [CLLocationCoordinate2D]
	let receivedAt: Date
	var isAssigned = true

	/// Corner counts allowed for a sector (packet record v1.4, Section 3).
	static let allowedCornerCounts = 3...24

	/// True when the corners describe an area MaroonNet accepts.
	var isValid: Bool {
		Self.allowedCornerCounts.contains(corners.count)
	}

	/// True when `position` is inside this assignment's area.
	func contains(_ position: CLLocationCoordinate2D) -> Bool {
		SectorGeometry.contains(position, corners: corners)
	}
}

/// Keeps every sector the phone has received, by ID, and which one is the searcher's current
/// assignment. A sector with an ID already held replaces the old one (packet record point 6).
@MainActor @Observable
final class AssignmentStore {
	static let shared: AssignmentStore = {
		let store = AssignmentStore()
		#if DEBUG
		// Test builds start with a demo area, so the map and banner can be tried without a radio.
		store.receive(.demo)
		#endif
		return store
	}()

	/// Every sector received, by ID: assignments and reference sectors.
	private(set) var assignments: [Int: Assignment] = [:]

	/// The most recently received assignment (type 1), unless a later reference copy of the
	/// same sector (type 2) took it away. The banner and the maroon outline show this one.
	private(set) var current: Assignment?

	/// Stores `assignment`. An assignment (type 1) becomes current. A reference sector (type 2)
	/// never does, and if it has the current assignment's ID, there is no current assignment
	/// any more: the command post took it away. Returns false, and changes nothing, if the
	/// sector is not a valid area.
	@discardableResult
	func receive(_ assignment: Assignment) -> Bool {
		guard assignment.isValid else { return false }
		assignments[assignment.id] = assignment
		if assignment.isAssigned {
			current = assignment
		} else if current?.id == assignment.id {
			current = nil
		}
		return true
	}

	/// Forgets every assignment, for example at the end of a mission.
	func removeAll() {
		assignments.removeAll()
		current = nil
	}
}
