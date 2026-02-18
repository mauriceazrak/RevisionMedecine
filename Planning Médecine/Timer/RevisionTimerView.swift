import SwiftUI

/// Vue principale du timer de révision
struct RevisionTimerView: View {
    @ObservedObject var timerManager = RevisionTimerManager.shared
    @Environment(\.dismiss) var dismiss
    
    let subject: Subject?
    
    @State private var showSettings = false
    @State private var showCompletionAlert = false
    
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
                
                // Boutons d'action rapide
                quickActionsView
            }
            .padding()
        }
        .onReceive(NotificationCenter.default.publisher(for: .timerCompleted)) { _ in
            showCompletionAlert = true
        }
        .alert("⏱️ Temps écoulé!", isPresented: $showCompletionAlert) {
            Button("Terminer") {
                dismiss()
            }
            Button("+ 5 min") {
                timerManager.addTime(5)
            }
            Button("+ 10 min") {
                timerManager.addTime(10)
            }
        } message: {
            Text("Votre session de révision est terminée.\nSouhaitez-vous ajouter du temps ?")
        }
        .sheet(isPresented: $showSettings) {
            TimerSettingsView(subject: subject)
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
                
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.title2)
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            
            if let subject = subject {
                Text(subject.nom ?? "Révision")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                if let category = subject.category {
                    Text(category)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                }
            } else {
                Text("Timer de Révision")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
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
                .trim(from: 0, to: timerManager.progress)
                .stroke(
                    Color.white,
                    style: StrokeStyle(lineWidth: 20, lineCap: .round)
                )
                .frame(width: 280, height: 280)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.1), value: timerManager.progress)
            
            // Temps restant
            VStack(spacing: 8) {
                Text(timerManager.formattedTimeRemaining())
                    .font(.system(size: 60, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("\(timerManager.progressPercentage())%")
                    .font(.title3)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
    }
    
    private var controlsView: some View {
        HStack(spacing: 40) {
            if !timerManager.isRunning {
                // Bouton Start
                Button {
                    if let subject = subject {
                        timerManager.startTimer(for: subject)
                    } else {
                        timerManager.startCustomTimer(duration: 25 * 60) // 25 min par défaut
                    }
                } label: {
                    VStack {
                        Image(systemName: "play.fill")
                            .font(.system(size: 40))
                        Text("Démarrer")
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
                        Text(timerManager.isPaused ? "Reprendre" : "Pause")
                            .font(.caption)
                    }
                    .foregroundColor(.white)
                }
                
                // Bouton Stop
                Button {
                    timerManager.stopTimer()
                } label: {
                    VStack {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 40))
                        Text("Arrêter")
                            .font(.caption)
                    }
                    .foregroundColor(.white)
                }
            }
        }
    }
    
    private var quickActionsView: some View {
        HStack(spacing: 20) {
            if timerManager.isRunning {
                quickActionButton("+5 min", systemImage: "plus.circle") {
                    timerManager.addTime(5)
                }
                
                quickActionButton("+10 min", systemImage: "plus.circle") {
                    timerManager.addTime(10)
                }
            }
        }
        .padding(.bottom, 20)
    }
    
    private func quickActionButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: systemImage)
                Text(title)
            }
            .font(.subheadline)
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.2))
            .cornerRadius(20)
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
    let presetDurations = [15, 25, 30, 45, 60, 90, 120]
    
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
                if let subject = subject, let category = subject.category {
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
                        
                        if let duration = customDurations[category] {
                            HStack {
                                Text("Durée définie pour \(category)")
                                Spacer()
                                Text("\(duration) min")
                                    .foregroundColor(.secondary)
                            }
                        }
                    } header: {
                        Text("Durée pour \(category)")
                    }
                }
                
                // Toutes les durées personnalisées
                Section {
                    ForEach(Array(customDurations.keys.sorted()), id: \.self) { category in
                        HStack {
                            Text(category)
                            Spacer()
                            Text("\(customDurations[category] ?? 0) min")
                                .foregroundColor(.secondary)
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
            if let subject = subject, let category = subject.category {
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

#Preview {
    RevisionTimerView(subject: nil)
}