import Foundation

public enum Messages {
    public static func money(_ cents: Int) -> String {
        "$\(cents / 100).\(String(format: "%02d", cents % 100))"
    }

    public static func time(_ date: Date, in zone: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: zone) ?? .current
        formatter.dateFormat = "MMM d, h:mm a zzz"
        return formatter.string(from: date)
    }

    public static func notice(_ stop: Stop) -> String {
        let zone = stop.timeZone
        var lines = ["Load #\(stop.load): I arrived at \(stop.facility) at \(time(stop.arrived, in: zone))."]
        if let appointment = stop.appointment {
            lines.append("Appointment: \(time(appointment, in: zone)).")
        }
        lines.append("Free time ends \(time(stop.freeEnd, in: zone)). Detention after that is "
                     + "\(money(stop.terms.centsPerHour))/hr. Please confirm.")
        return lines.joined(separator: "\n")
    }

    public static func claim(_ stop: Stop) -> [String] {
        guard let departed = stop.departed else { return [] }
        let zone = stop.timeZone
        let minutes = stop.billableMinutes(at: departed)
        var lines = ["Load #\(stop.load) - \(stop.facility)", "Arrived: \(time(stop.arrived, in: zone))"]
        if let appointment = stop.appointment {
            lines.append("Appointment: \(time(appointment, in: zone))" + (stop.isLate ? " (arrived after)" : ""))
        }
        lines += ["Free time: \(time(stop.freeStart, in: zone)) to \(time(stop.freeEnd, in: zone))",
                  "Departed: \(time(departed, in: zone))",
                  "Billable detention: \(minutes / 60) h \(minutes % 60) min at \(money(stop.terms.centsPerHour))/hr",
                  "Amount due: \(money(stop.amountCents(at: departed)))"]
        return lines
    }
}
