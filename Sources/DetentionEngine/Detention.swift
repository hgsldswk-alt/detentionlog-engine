import Foundation

public struct Terms: Codable, Equatable {
    public var freeMinutes: Int
    public var centsPerHour: Int
    public var blockMinutes: Int
    public var roundUp: Bool
    public var capCents: Int?

    public init(freeMinutes: Int = 120, centsPerHour: Int = 5000, blockMinutes: Int = 15,
                roundUp: Bool = false, capCents: Int? = nil) {
        self.freeMinutes = freeMinutes
        self.centsPerHour = centsPerHour
        self.blockMinutes = max(1, blockMinutes)
        self.roundUp = roundUp
        self.capCents = capCents
    }
}

public struct Stop: Codable, Equatable {
    public var load: String
    public var facility: String
    public var appointment: Date?
    public var arrived: Date
    public var departed: Date?
    public var terms: Terms
    public var timeZone: String

    public init(load: String, facility: String, appointment: Date?, arrived: Date, departed: Date? = nil,
                terms: Terms = Terms(), timeZone: String = TimeZone.current.identifier) {
        self.load = load
        self.facility = facility
        self.appointment = appointment
        self.arrived = arrived
        self.departed = departed
        self.terms = terms
        self.timeZone = timeZone
    }

    public var freeStart: Date { max(arrived, appointment ?? arrived) }
    public var isLate: Bool { appointment.map { arrived > $0 } ?? false }
    public var freeEnd: Date { freeStart.addingTimeInterval(Double(terms.freeMinutes) * 60) }

    public func alertDate(leadMinutes: Int = 15) -> Date {
        max(freeStart, freeEnd.addingTimeInterval(-Double(leadMinutes) * 60))
    }

    public func billableMinutes(at now: Date) -> Int {
        let end = departed ?? now
        let over = Int(end.timeIntervalSince(freeEnd) / 60)
        guard over > 0 else { return 0 }
        let block = terms.blockMinutes
        return (terms.roundUp ? (over + block - 1) / block : over / block) * block
    }

    public func amountCents(at now: Date) -> Int {
        let raw = (billableMinutes(at: now) * terms.centsPerHour + 30) / 60
        return terms.capCents.map { min(raw, $0) } ?? raw
    }

    public enum Phase: Equatable {
        case free(minutesLeft: Int), ending(minutesLeft: Int), billing(minutes: Int), departed
    }

    public func phase(at now: Date, leadMinutes: Int = 15) -> Phase {
        if departed != nil { return .departed }
        let left = Int((freeEnd.timeIntervalSince(now) / 60).rounded(.up))
        if left > leadMinutes { return .free(minutesLeft: left) }
        if left > 0 { return .ending(minutesLeft: left) }
        return .billing(minutes: Int(now.timeIntervalSince(freeEnd) / 60))
    }
}
