import SwiftUI

/// Vue principale du timer de révision avec ajustement de durée AVANT démarrage
struct RevisionTimerView: View {
    @ObservedObject var timerManager = RevisionTimerManager.shared
    @Environment(\.dismiss) var dismiss
    
    let subject: Subject?
    
    @State private var showCompletionAlert = false
    @State private var initialDuration: TimeInterval = 45 * 60  // ✅ Durée initiale modifiable
    @State private var showPomodoroAlert = false
    @State private var completedPomodoroPhase: RevisionTimerManager.PomodoroPhase = .work
    @State private var isPomodoroMode = false
    
    var body: some View {
        ZStack {
            // Background dégradé
            LinearGradient(
                colors: [Color.blue.opacity(0.6), Color.purple.opacity(0.6)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                // Header
                headerView
                
                Spacer()
                
                // Timer circulaire
                timerCircleView
                
                Spacer()
                
                // Contrôles
                controlsView
                
                // ✅ BOUTONS +/- TOUJOURS VISIBLES
                quickActionsView
            }
            .padding()
        }
        .onAppear {
            // Définir la durée initiale basée sur le sujet
            if let subject = subject {
                let category = subject.category
                let minutes = timerManager.getCustomDuration(for: category)
                initialDuration = TimeInterval(minutes * 60)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .timerCompleted)) { _ in
            showCompletionAlert = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .pomodoroPhaseCompleted)) { notification in
            if let phase = notification.object as? RevisionTimerManager.PomodoroPhase {
                completedPomodoroPhase = phase
                showPomodoroAlert = true
            }
        }
        .alert(pomodoroAlertTitle, isPresented: $showPomodoroAlert) {
            Button(L("pomodoro.alert.next")) {
                timerManager.advancePomodoroPhase()
            }
            Button(L("pomodoro.alert.stop"), role: .destructive) {
                timerManager.stopPomodoro()
                isPomodoroMode = false
            }
        } message: {
            Text(pomodoroAlertMessage)
        }
        .alert(L("timer.completed.title"), isPresented: $showCompletionAlert) {            Button(L("timer.completed.finish")) {
                dismiss()
            }
            Button(L("timer.completed.add5")) {
                timerManager.addTime(5)
            }
            Button(L("timer.completed.add10")) {
                timerManager.addTime(10)
            }
        } message: {
            Text(L("timer.completed.message"))
        }
    }
    
    private var pomodoroAlertTitle: String {
        switch completedPomodoroPhase {
        case .work:
            return L("pomodoro.alert.work_done.title")
        case .shortBreak, .longBreak:
            return L("pomodoro.alert.break_done.title")
        }
    }

    private var pomodoroAlertMessage: String {
        switch completedPomodoroPhase {
        case .work:
            let cycle = timerManager.pomodoroCurrentCycle + 1
            let total = timerManager.pomodoroDurations.cyclesBeforeLongBreak
            let nextPhase = cycle >= total
                ? L("pomodoro.phase.long_break")
                : L("pomodoro.phase.short_break")
            return String(format: L("pomodoro.alert.work_done.message"), cycle, total, nextPhase)
        case .shortBreak:
            return L("pomodoro.alert.short_break_done.message")
        case .longBreak:
            return L("pomodoro.alert.long_break_done.message")
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        VStack(spacing: 8) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.white.opacity(0.8))
                }
                
                Spacer()
            }
            
            if let subject = subject {
                Text(subject.name)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text(CategoryManager.displayName(for: subject.category))
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.8))
            } else {
                Text(L("timer.title"))
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            // Toggle Pomodoro (seulement si pas encore démarré)
            if !timerManager.isRunning {
                Button {
                    withAnimation(.spring()) {
                        isPomodoroMode.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("🍅")
                        Text(L("pomodoro.toggle"))
                            .font(.system(size: 13, weight: .semibold))
                        Image(systemName: isPomodoroMode ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(isPomodoroMode ? .green : .white.opacity(0.6))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(isPomodoroMode ? Color.green.opacity(0.3) : Color.white.opacity(0.15))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.3), lineWidth: 1))
                    )
                }
            }

            // Indicateur de phase si Pomodoro actif
            if timerManager.isPomodoroMode && timerManager.isRunning {
                PomodoroStatusBar(
                    phase: timerManager.pomodoroPhase,
                    currentCycle: timerManager.pomodoroCurrentCycle,
                    totalCycles: timerManager.pomodoroDurations.cyclesBeforeLongBreak
                )
            }
        }
    }
    
    private var timerCircleView: some View {
        ZStack {
            // Cercle de fond
            Circle()
                .stroke(Color.white.opacity(0.3), lineWidth: 20)
                .frame(width: 280, height: 280)
            
            // Cercle de progression
            Circle()
                .trim(from: 0, to: timerManager.isRunning ? timerManager.progress : 0)
                .stroke(
                    timerManager.isPomodoroMode ? pomodoroPhaseColor : Color.white,
                    style: StrokeStyle(lineWidth: 20, lineCap: .round)
                )
                .frame(width: 280, height: 280)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.1), value: timerManager.progress)
            
            // Temps affiché
            VStack(spacing: 8) {
                Text(displayedTime())
                    .font(.system(size: 60, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .monospacedDigit()
                
                if timerManager.isRunning {
                    Text("\(timerManager.progressPercentage())%")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.8))
                } else {
                    Text(L("timer.ready"))                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }
            }
        }
    }
    
    private var pomodoroPhaseColor: Color {
        switch timerManager.pomodoroPhase {
        case .work:       return .white
        case .shortBreak: return Color.green.opacity(0.9)
        case .longBreak:  return Color.mint.opacity(0.9)
        }
    }
    
    private var controlsView: some View {
        HStack(spacing: 40) {
            if !timerManager.isRunning {
                // Bouton Start
                Button {
                    startTimer()
                } label: {
                    VStack {
                        Image(systemName: "play.fill")
                            .font(.system(size: 40))
                        Text(L("timer.start"))
                            .font(.caption)
                    }
                    .foregroundColor(.white)
                }
            } else {
                // Bouton Pause/Resume
                Button {
                    if timerManager.isPaused {
                        timerManager.resumeTimer()
                    } else {
                        timerManager.pauseTimer()
                    }
                } label: {
                    VStack {
                        Image(systemName: timerManager.isPaused ? "play.fill" : "pause.fill")
                            .font(.system(size: 40))
                        Text(timerManager.isPaused ? L("timer.resume") : L("timer.pause"))
                            .font(.caption)
                    }
                    .foregroundColor(.white)
                }
                
                // Bouton Stop
                Button {
                    timerManager.stopTimer()
                    // Réinitialiser à la durée initiale
                    if let subject = subject {
                        let category = subject.category
                        let minutes = timerManager.getCustomDuration(for: category)
                        initialDuration = TimeInterval(minutes * 60)
                    }
                } label: {
                    VStack {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 40))
                        Text(L("timer.stop"))
                            .font(.caption)
                    }
                    .foregroundColor(.white)
                }
            }
        }
    }
    
    // ✅ NOUVELLE VERSION : Boutons +/- TOUJOURS VISIBLES
    private var quickActionsView: some View {
        VStack(spacing: 16) {
            // Ligne 1 : Boutons pour AJOUTER
            HStack(spacing: 16) {
                quickActionButton(L("timer.add5min"), systemImage: "plus.circle.fill", color: .green) {
                    if timerManager.isRunning {
                        timerManager.addTime(5)
                    } else {
                        initialDuration += 5 * 60
                    }
                }
                
                quickActionButton(L("timer.add10min"), systemImage: "plus.circle.fill", color: .green) {                    if timerManager.isRunning {
                        timerManager.addTime(10)
                    } else {
                        initialDuration += 10 * 60
                    }
                }
            }
            
            // Ligne 2 : Boutons pour RETIRER
            HStack(spacing: 16) {
                quickActionButton(L("timer.remove5min"), systemImage: "minus.circle.fill", color: .orange) {                    if timerManager.isRunning {
                        timerManager.removeTime(5)
                    } else {
                        // Ne pas descendre en dessous de 5 minutes
                        if initialDuration > 5 * 60 {
                            initialDuration -= 5 * 60
                        }
                    }
                }
                
                quickActionButton(L("timer.remove10min"), systemImage: "minus.circle.fill", color: .orange) {
                    if timerManager.isRunning {
                        timerManager.removeTime(10)
                    } else {
                        // Ne pas descendre en dessous de 5 minutes
                        if initialDuration > 10 * 60 {
                            initialDuration -= 10 * 60
                        } else if initialDuration > 5 * 60 {
                            initialDuration = 5 * 60  // Minimum 5 minutes
                        }
                    }
                }
            }
            
            // Ligne 3 : Boutons de durées prédéfinies (seulement si pas démarré)
            if !timerManager.isRunning {
                VStack(spacing: 8) {
                    Text(L("timer.preset_durations"))
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                    
                    HStack(spacing: 12) {
                        ForEach([15, 20, 30, 45, 60, 90], id: \.self) { minutes in
                            Button {
                                initialDuration = TimeInterval(minutes * 60)
                            } label: {
                                Text("\(minutes)")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 40, height: 32)
                                    .background(
                                        initialDuration == TimeInterval(minutes * 60)
                                        ? Color.white.opacity(0.3)
                                        : Color.white.opacity(0.15)
                                    )
                                    .cornerRadius(8)
                            }
                        }
                    }
                }
            }
        }
        .padding(.bottom, 20)
    }
    
    private func quickActionButton(_ title: String, systemImage: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(color.opacity(0.25))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(color.opacity(0.5), lineWidth: 1.5)
                    )
            )
        }
    }
    
    // ✅ HELPER : Afficher le temps
    private func displayedTime() -> String {
        if timerManager.isRunning {
            return timerManager.formattedTimeRemaining()
        } else {
            let minutes = Int(initialDuration) / 60
            let seconds = Int(initialDuration) % 60
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    // ✅ HELPER : Démarrer avec la durée configurée
    private func startTimer() {
        if isPomodoroMode {
            timerManager.startPomodoro(for: subject)
        } else if let subject = subject {
            timerManager.startTimer(for: subject, duration: initialDuration)
        } else {
            timerManager.startCustomTimer(duration: initialDuration)
        }
    }
}

/// Vue de configuration des durées par matière
struct TimerSettingsView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var timerManager = RevisionTimerManager.shared
    
    let subject: Subject?
    
    @State private var customDurations: [String: Int] = [:]
    @State private var newDuration: String = ""
    
    // Durées prédéfinies
    let presetDurations = [15, 20, 25, 30, 45, 60, 90, 120]
    
    var body: some View {
        NavigationView {
            List {
                // Durées rapides
                Section {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        ForEach(presetDurations, id: \.self) { minutes in
                            presetButton(minutes: minutes)
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("Durées Rapides")
                }
                
                // Durée personnalisée pour cette matière
                if let subject = subject {
                    let category = subject.category
                    
                    Section {
                        HStack {
                            TextField("Minutes", text: $newDuration)
                                .keyboardType(.numberPad)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                            
                            Button("Définir") {
                                if let minutes = Int(newDuration), minutes > 0 {
                                    timerManager.setCustomDuration(minutes, for: category)
                                    customDurations[category] = minutes
                                    newDuration = ""
                                }
                            }
                            .disabled(newDuration.isEmpty)
                        }
                        
                        let currentDuration = customDurations[category] ?? 0
                        if currentDuration > 0 {
                            HStack {
                                Text("Durée définie pour \(CategoryManager.displayName(for: category))")
                                Spacer()
                                Text("\(currentDuration) min")
                                    .foregroundColor(.secondary)
                            }
                        }
                    } header: {
                        Text("Durée pour \(CategoryManager.displayName(for: category))")
                    }
                }
                
                // Toutes les durées personnalisées
                Section {
                    let validDurations = customDurations.filter { $0.value > 0 }
                    if validDurations.isEmpty {
                        Text("Aucune durée personnalisée")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(Array(validDurations.keys.sorted()), id: \.self) { category in
                            if let duration = customDurations[category], duration > 0 {
                                HStack {
                                    Text(CategoryManager.displayName(for: category))
                                    Spacer()
                                    Text("\(duration) min")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Durées Personnalisées par Matière")
                }
            }
            .navigationTitle("Configuration Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                loadCustomDurations()
            }
        }
    }
    
    private func presetButton(minutes: Int) -> some View {
        Button {
            if let subject = subject {
                let category = subject.category
                timerManager.setCustomDuration(minutes, for: category)
                customDurations[category] = minutes
            } else {
                timerManager.startCustomTimer(duration: TimeInterval(minutes * 60))
                dismiss()
            }
        } label: {
            VStack {
                Text("\(minutes)")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("min")
                    .font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue.opacity(0.1))
            .cornerRadius(12)
        }
    }
    
    private func loadCustomDurations() {
        customDurations = timerManager.getAllCustomDurations()
    }
}

/// Barre d'état Pomodoro affichée pendant une session active
struct PomodoroStatusBar: View {
    let phase: RevisionTimerManager.PomodoroPhase
    let currentCycle: Int
    let totalCycles: Int

    var body: some View {
        HStack(spacing: 10) {
            // Icône de phase
            Image(systemName: phase.icon)
                .font(.system(size: 14, weight: .semibold))

            Text(phase.label())
                .font(.system(size: 13, weight: .semibold))

            Spacer()

            // Indicateurs de cycles (petits ronds)
            HStack(spacing: 5) {
                ForEach(0..<totalCycles, id: \.self) { index in
                    Circle()
                        .fill(index < currentCycle ? Color.white : Color.white.opacity(0.3))
                        .frame(width: 8, height: 8)
                }
            }
        }
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(phaseColor.opacity(0.25))
                .overlay(Capsule().strokeBorder(phaseColor.opacity(0.5), lineWidth: 1))
        )
    }

    private var phaseColor: Color {
        switch phase {
        case .work:       return .white
        case .shortBreak: return .green
        case .longBreak:  return .mint
        }
    }
}
