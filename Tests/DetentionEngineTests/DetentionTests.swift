import XCTest
@testable import DetentionEngine

final class DetentionTests: XCTestCase {
    private let zone = "America/Chicago"

    private func date(_ text: String) -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: zone)
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.date(from: text)!
    }

    private func stop(appointment: String? = "2026-12-23 08:00", arrived: String, departed: String? = nil,
                      terms: Terms = Terms()) -> Stop {
        Stop(load: "4411", facility: "Cold Storage Dock 3", appointment: appointment.map(date),
             arrived: date(arrived), departed: departed.map(date), terms: terms, timeZone: zone)
    }

    func testEarlyArrivalStartsAtAppointment() {
        let s = stop(arrived: "2026-12-23 07:10")
        XCTAssertEqual(s.freeStart, date("2026-12-23 08:00"))
        XCTAssertEqual(s.freeEnd, date("2026-12-23 10:00"))
        XCTAssertFalse(s.isLate)
    }

    func testLateArrivalAndFirstComeFirstServed() {
        let late = stop(arrived: "2026-12-23 08:30")
        XCTAssertTrue(late.isLate)
        XCTAssertEqual(late.freeStart, date("2026-12-23 08:30"))
        let walkIn = stop(appointment: nil, arrived: "2026-12-23 06:00")
        XCTAssertFalse(walkIn.isLate)
        XCTAssertEqual(walkIn.freeEnd, date("2026-12-23 08:00"))
    }

    func testNothingInsideFreeTime() {
        let s = stop(arrived: "2026-12-23 08:00", departed: "2026-12-23 10:00")
        XCTAssertEqual(s.billableMinutes(at: s.departed!), 0)
        XCTAssertEqual(s.amountCents(at: s.departed!), 0)
    }

    func testCompletedBlocksOnly() {
        let s = stop(arrived: "2026-12-23 08:00", departed: "2026-12-23 12:37")
        XCTAssertEqual(s.billableMinutes(at: s.departed!), 150)
        XCTAssertEqual(s.amountCents(at: s.departed!), 12500)
    }

    func testRoundUpAndCap() {
        let up = stop(arrived: "2026-12-23 08:00", departed: "2026-12-23 10:01",
                      terms: Terms(centsPerHour: 4500, roundUp: true))
        XCTAssertEqual(up.billableMinutes(at: up.departed!), 15)
        XCTAssertEqual(up.amountCents(at: up.departed!), 1125)
        let capped = stop(arrived: "2026-12-23 08:00", departed: "2026-12-23 20:00",
                          terms: Terms(capCents: 25000))
        XCTAssertEqual(capped.amountCents(at: capped.departed!), 25000)
    }

    func testDaylightSavingNight() {
        let s = stop(appointment: nil, arrived: "2027-03-14 00:30", departed: "2027-03-14 04:30")
        XCTAssertEqual(s.billableMinutes(at: s.departed!), 60)
    }

    func testPhases() {
        let s = stop(arrived: "2026-12-23 08:00")
        XCTAssertEqual(s.phase(at: date("2026-12-23 09:00")), .free(minutesLeft: 60))
        XCTAssertEqual(s.phase(at: date("2026-12-23 09:50")), .ending(minutesLeft: 10))
        XCTAssertEqual(s.phase(at: date("2026-12-23 10:20")), .billing(minutes: 20))
        XCTAssertEqual(s.alertDate(), date("2026-12-23 09:45"))
        XCTAssertEqual(stop(arrived: "2026-12-23 08:00", departed: "2026-12-23 09:00").phase(at: Date()), .departed)
    }

    func testMessages() {
        XCTAssertEqual(Messages.money(5), "$0.05")
        XCTAssertEqual(Messages.money(12500), "$125.00")
        let notice = Messages.notice(stop(arrived: "2026-12-23 07:45"))
        XCTAssertTrue(notice.contains("Load #4411"))
        XCTAssertTrue(notice.contains("Free time ends Dec 23, 10:00 AM CST"), notice)
        let claim = Messages.claim(stop(arrived: "2026-12-23 08:00", departed: "2026-12-23 12:37"))
        XCTAssertTrue(claim.contains("Billable detention: 2 h 30 min at $50.00/hr"), claim.joined(separator: "\n"))
        XCTAssertEqual(claim.last, "Amount due: $125.00")
    }
}
