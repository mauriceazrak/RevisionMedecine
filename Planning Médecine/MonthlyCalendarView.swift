import SwiftUI

/// Vue calendrier mensuelle avec heatmap de densité de révisions
struct MonthlyCalendarView: View {
    @State private var currentMonth = Date()
    @State private var selectedDate: Date?
    
    let revisionManager = RevisionManager()
    
    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    
    var body: some View {
        VStack(spacing: 0) {
            // Header avec navigation
            monthNavigationHeader
            
            // Jours de la semaine
            weekdayHeader
            
            // Grille du calendrier
            calendarGrid
            
            // Détails du jour sélectionné
            if let selectedDate = selectedDate {
                selectedDateDetails(for: selectedDate)
            }
            
            // Légende de la heatmap
            heatmapLegend
        }
        .padding()
        .background(Color(.systemBackground))
    }
    
    // MARK: - Subviews
    
    private var monthNavigationHeader: some View {
        HStack {
            Button {
                changeMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .foregroundColor(.blue)
            }
            
            Spacer()
            
            Text(monthYearString)
                .font(.title2)
                .fontWeight(.bold)
            
            Spacer()
            
            Button {
                changeMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.title3)
                    .foregroundColor(.blue)
            }
            
            Button {
                currentMonth = Date()
            } label: {
                Image(systemName: "calendar.circle.fill")
                    .font(.title3)
                    .foregroundColor(.blue)
            }
            .padding(.leading, 8)
        }
        .padding(.vertical, 12)
    }
    
    private var weekdayHeader: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(weekdaySymbols, id: \.self) { weekday in
                Text(weekday)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.bottom, 8)
    }
    
    private var calendarGrid: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(daysInMonth, id: \.self) { date in
                if let date = date {
                    dayCell(for: date)
                } else {
                    Color.clear
                        .frame(height: 50)
                }
            }
        }
    }
    
    private func dayCell(for date: Date) -> some View {
        let sessionsCount = getSessionsCount(for: date)
        let intensity = getIntensity(for: sessionsCount)
        let isToday = calendar.isDateInToday(date)
        let isSelected = selectedDate != nil && calendar.isDate(date, inSameDayAs: selectedDate!)
        
        return Button {
            selectedDate = isSelected ? nil : date
        } label: {
            VStack(spacing: 4) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.system(size: 16, weight: isToday ? .bold : .regular))
                    .foregroundColor(isToday ? .white : (isSelected ? .white : .primary))
                
                if sessionsCount > 0 {
                    Text("\(sessionsCount)")
                        .font(.caption2)
                        .foregroundColor(isSelected ? .white : .secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        isSelected ? Color.blue :
                        isToday ? Color.blue.opacity(0.7) :
                        intensity.color
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(isToday ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
    }
    
    private func selectedDateDetails(for date: Date) -> some View {
        let sessions = getSessions(for: date)
        
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(dateString(for: date))
                    .font(.headline)
                
                Spacer()
                
                Button {
                    selectedDate = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
            
            if sessions.isEmpty {
                Text("Aucune révision prévue")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ScrollView {
                    ForEach(sessions, id: \.id) { session in
                        sessionRow(session)
                    }
                }
                .frame(maxHeight: 200)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
        .padding(.top, 16)
    }
    
    private func sessionRow(_ session: RevisionSession) -> some View {
        HStack {
            Circle()
                .fill(Color.blue)
                .frame(width: 8, height: 8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(session.subject?.nom ?? "Cours inconnu")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if let category = session.subject?.category {
                    Text(category)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if let daysOverdue = session.daysOverdue, daysOverdue > 0 {
                Text("Retard: \(daysOverdue)j")
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(8)
            } else {
                Text("J+\(session.dayNumber)")
                    .font(.caption)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(8)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(8)
    }
    
    private var heatmapLegend: some View {
        HStack(spacing: 4) {
            Text("Moins")
                .font(.caption2)
                .foregroundColor(.secondary)
            
            ForEach(0..<5) { level in
                RoundedRectangle(cornerRadius: 3)
                    .fill(getIntensity(for: level * 2).color)
                    .frame(width: 20, height: 20)
            }
            
            Text("Plus")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.top, 16)
    }
    
    // MARK: - Helper Functions
    
    private var weekdaySymbols: [String] {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        return formatter.veryShortWeekdaySymbols
    }
    
    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: currentMonth).capitalized
    }
    
    private func dateString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.dateStyle = .full
        return formatter.string(from: date).capitalized
    }
    
    private var daysInMonth: [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: currentMonth),
              let monthFirstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start) else {
            return []
        }
        
        var days: [Date?] = []
        var currentDate = monthFirstWeek.start
        
        while days.count < 42 { // 6 semaines max
            if calendar.isDate(currentDate, equalTo: currentMonth, toGranularity: .month) {
                days.append(currentDate)
            } else {
                days.append(nil)
            }
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate) ?? currentDate
        }
        
        return days
    }
    
    private func changeMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newMonth
            selectedDate = nil
        }
    }
    
    private func getSessionsCount(for date: Date) -> Int {
        return getSessions(for: date).count
    }
    
    private func getSessions(for date: Date) -> [RevisionSession] {
        let allSessions = revisionManager.sessions
        return allSessions.filter { session in
            calendar.isDate(session.scheduledDate, inSameDayAs: date)
        }
    }
    
    private func getIntensity(for count: Int) -> (level: Int, color: Color) {
        switch count {
        case 0:
            return (0, Color.gray.opacity(0.1))
        case 1...2:
            return (1, Color.green.opacity(0.3))
        case 3...4:
            return (2, Color.green.opacity(0.5))
        case 5...7:
            return (3, Color.orange.opacity(0.6))
        default:
            return (4, Color.red.opacity(0.7))
        }
    }
}

#Preview {
    MonthlyCalendarView()
}