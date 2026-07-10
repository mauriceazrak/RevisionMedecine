import SwiftUI

/// Vue calendrier mensuelle avec heatmap de densité de révisions - LOCALISÉE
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
            // ✅ Bouton mois précédent
            Button {
                changeMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .foregroundColor(.blue)
            }
            .accessibilityLabel(L("calendar.previous_month"))
            
            Spacer()
            
            // ✅ Mois et année localisés
            Text(localizedMonthYear)
                .font(.title2)
                .fontWeight(.bold)
            
            Spacer()
            
            // ✅ Bouton mois suivant
            Button {
                changeMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.title3)
                    .foregroundColor(.blue)
            }
            .accessibilityLabel(L("calendar.next_month"))
            
            // ✅ Bouton aujourd'hui
            Button {
                currentMonth = Date()
            } label: {
                Image(systemName: "calendar.circle.fill")
                    .font(.title3)
                    .foregroundColor(.blue)
            }
            .accessibilityLabel(L("calendar.today_button"))
            .padding(.leading, 8)
        }
        .padding(.vertical, 12)
    }
    
    private var weekdayHeader: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            // ✅ Jours de la semaine localisés
            ForEach(localizedWeekdaySymbols, id: \.self) { weekday in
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
                // ✅ Date localisée
                Text(localizedDateString(for: date))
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
                // ✅ Message localisé
                Text(L("calendar.no_sessions"))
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
                Text(getSubjectName(for: session))
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if let category = getSubjectCategory(for: session) {
                    Text(category)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Text("J+\(session.jDay)")
                .font(.caption)
                .foregroundColor(.blue)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(8)
    }
    
    private var heatmapLegend: some View {
        HStack(spacing: 4) {
            // ✅ Légende localisée
            Text(L("calendar.legend.none"))
                .font(.caption2)
                .foregroundColor(.secondary)
            
            ForEach(0..<5) { level in
                RoundedRectangle(cornerRadius: 3)
                    .fill(getIntensity(for: level * 2).color)
                    .frame(width: 20, height: 20)
            }
            
            Text(L("calendar.legend.heavy"))
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.top, 16)
    }
    
    // MARK: - Helper Functions
    
    // ✅ Nom du cours localisé
    private func getSubjectName(for session: RevisionSession) -> String {
        if let subject = revisionManager.subjects.first(where: { $0.id == session.subjectId }) {
            return subject.name
        }
        return L("common.unknown_subject")
    }
    
    private func getSubjectCategory(for session: RevisionSession) -> String? {
        if let subject = revisionManager.subjects.first(where: { $0.id == session.subjectId }) {
            return subject.category
        }
        return nil
    }
    
    // ✅ JOURS DE LA SEMAINE LOCALISÉS
    private var localizedWeekdaySymbols: [String] {
        return [
            L("calendar.weekday.mon"),
            L("calendar.weekday.tue"),
            L("calendar.weekday.wed"),
            L("calendar.weekday.thu"),
            L("calendar.weekday.fri"),
            L("calendar.weekday.sat"),
            L("calendar.weekday.sun")
        ]
    }
    
    // ✅ MOIS ET ANNÉE LOCALISÉS
    private var localizedMonthYear: String {
        let monthComponent = calendar.component(.month, from: currentMonth)
        let year = calendar.component(.year, from: currentMonth)
        
        // Obtenir le nom du mois localisé
        let monthKey = "month.\(monthName(for: monthComponent))"
        let localizedMonth = L(monthKey)
        
        return "\(localizedMonth) \(year)"
    }
    
    // ✅ DATE COMPLÈTE LOCALISÉE (pour les détails)
    private func localizedDateString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current  // ✅ Utilise la locale actuelle (pas fr_FR en dur)
        formatter.dateStyle = .full
        let dateString = formatter.string(from: date)
        return dateString.prefix(1).uppercased() + dateString.dropFirst()
    }
    
    /// Obtenir le nom de clé du mois (january, february, etc.)
    private func monthName(for month: Int) -> String {
        switch month {
        case 1: return "january"
        case 2: return "february"
        case 3: return "march"
        case 4: return "april"
        case 5: return "may"
        case 6: return "june"
        case 7: return "july"
        case 8: return "august"
        case 9: return "september"
        case 10: return "october"
        case 11: return "november"
        case 12: return "december"
        default: return "january"
        }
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
