import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var game: GameStore
    @State private var showEditor = false
    @State private var showSettings = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(colors: [Color(red: 0.025, green: 0.04, blue: 0.12), .black],
                               startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                VStack(spacing: 12) {
                    header
                    HStack(spacing: 12) {
                        teamPanel(0)
                        board
                        teamPanel(1)
                    }
                    controls
                }
                .padding(geo.size.width < 700 ? 12 : 22)
                if game.showWinner { winnerOverlay }
            }
        }
        .sheet(isPresented: $showEditor) { editorSheet }
        .sheet(isPresented: $showSettings) { settingsSheet }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("100 CRISTIANOS DIJERON")
                    .font(.system(size: 25, weight: .black, design: .rounded)).foregroundStyle(.white)
                Text("EL JUEGO DE LAS RESPUESTAS")
                    .font(.caption2.weight(.bold)).tracking(3).foregroundStyle(.cyan)
            }
            Spacer()
            Button { game.toggleSound() } label: {
                Image(systemName: game.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
            }.buttonStyle(NeonButton())
            Button { showEditor = true } label: {
                Image(systemName: "list.bullet.rectangle")
            }.buttonStyle(NeonButton())
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill")
            }.buttonStyle(NeonButton())
        }
    }

    private func teamPanel(_ index: Int) -> some View {
        let color: Color = index == 0 ? .cyan : .pink
        return VStack(spacing: 12) {
            TextField("Nombre del equipo",
                text: Binding(get: { game.teams[index] }, set: { game.setTeam(index, $0) }))
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center).textFieldStyle(.plain)
                .padding(8).background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
            Text("\(game.scores[index])")
                .font(.system(size: 48, weight: .black, design: .rounded))
                .monospacedDigit().foregroundStyle(color).minimumScaleFactor(0.5).lineLimit(1)
            Text(index == game.activeTeam ? "TURNO ACTIVO" : "EQUIPO")
                .font(.caption2.weight(.heavy)).tracking(2)
                .foregroundStyle(index == game.activeTeam ? color : .white.opacity(0.45))
            Spacer(minLength: 0)
            Button("DAR TURNO") {
                if game.activeTeam != index { game.changeTurn() }
            }.font(.caption.bold()).buttonStyle(NeonButton(tint: color))
                .disabled(game.activeTeam == index)
        }
        .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .stroke(color.opacity(index == game.activeTeam ? 0.8 : 0.2), lineWidth: 2))
    }

    private var board: some View {
        VStack(spacing: 10) {
            Text(game.currentQuestion.prompt)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 8)
            ScrollView {
                VStack(spacing: 7) {
                    ForEach(Array(game.currentQuestion.answers.enumerated()), id: \.element.id) { index, answer in
                        Button { game.reveal(answer.id) } label: {
                            HStack(spacing: 10) {
                                Text(String(format: "%02d", index + 1))
                                    .font(.caption.bold()).foregroundStyle(.cyan).frame(width: 28)
                                Text(answer.revealed ? answer.text : "¿? ¿? ¿?")
                                    .font(.system(size: 16, weight: .heavy, design: .rounded)).lineLimit(1)
                                Spacer()
                                Text(answer.revealed ? "\(answer.points)" : "—")
                                    .font(.system(size: 19, weight: .black, design: .rounded))
                                    .foregroundStyle(.yellow).frame(width: 42)
                            }
                            .padding(.horizontal, 12).frame(height: 43)
                            .background(answer.revealed ? Color.cyan.opacity(0.18) : Color.white.opacity(0.07),
                                        in: RoundedRectangle(cornerRadius: 9))
                            .overlay(RoundedRectangle(cornerRadius: 9)
                                .stroke(answer.revealed ? Color.cyan.opacity(0.7) : Color.white.opacity(0.12), lineWidth: 1))
                        }.buttonStyle(.plain).disabled(answer.revealed)
                    }
                    if game.currentQuestion.answers.isEmpty {
                        Text("Agrega respuestas desde el editor").foregroundStyle(.white.opacity(0.5)).padding()
                    }
                }
            }
            HStack {
                Label("RONDA: \(game.revealedPoints)", systemImage: "star.fill").foregroundStyle(.yellow)
                Spacer()
                Text("MULTIPLICADOR ×\(game.multiplier)").foregroundStyle(.cyan).font(.caption.bold())
            }.font(.caption.bold())
        }
        .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.cyan.opacity(0.35), lineWidth: 1))
    }

    private var controls: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("ERRORES").font(.caption2.bold()).foregroundStyle(.white.opacity(0.6))
                HStack(spacing: 7) {
                    ForEach(0..<3) { i in
                        Image(systemName: "xmark").font(.title2.bold())
                            .foregroundStyle(i < game.strikes ? .red : .white.opacity(0.18))
                    }
                }
            }
            Button("ERROR") { game.strike() }.buttonStyle(NeonButton(tint: .red))
                .disabled(game.strikes >= 3 || game.roundAwarded)
            Button("REVELAR SIGUIENTE") { game.revealNext() }.buttonStyle(NeonButton(tint: .cyan))
            Menu {
                Button("×1") { game.setMultiplier(1) }
                Button("×2") { game.setMultiplier(2) }
                Button("×3") { game.setMultiplier(3) }
            } label: { Text("×\(game.multiplier)").font(.headline) }
                .buttonStyle(NeonButton(tint: .yellow))
            Button("SUMAR") { game.awardRound(to: game.activeTeam) }
                .buttonStyle(NeonButton(tint: .green))
                .disabled(game.roundAwarded || game.revealedPoints == 0)
            Button("ROBO") { game.steal() }.buttonStyle(NeonButton(tint: .orange))
                .disabled(game.roundAwarded || game.strikes < 3 || game.revealedPoints == 0)
            Button { game.nextQuestion() } label: { Image(systemName: "forward.fill") }
                .buttonStyle(NeonButton())
        }.frame(maxWidth: .infinity)
    }

    private var winnerOverlay: some View {
        ZStack {
            Color.black.opacity(0.9).ignoresSafeArea()
            VStack(spacing: 20) {
                Text("¡TENEMOS UN GANADOR!")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .multilineTextAlignment(.center).foregroundStyle(.yellow)
                Text(game.teams[game.scores[0] >= 300 ? 0 : 1])
                    .font(.system(size: 30, weight: .heavy)).foregroundStyle(.white)
                Button("NUEVA PARTIDA") { game.resetScores() }
                    .buttonStyle(NeonButton(tint: .green))
                Button("CERRAR") { game.showWinner = false }.buttonStyle(NeonButton())
            }.padding(30)
        }
    }

    private var editorSheet: some View {
        NavigationStack {
            Form {
                Section("Preguntas") {
                    TextField("Nueva pregunta", text: $game.editorPrompt)
                    Button("Agregar pregunta") { game.addQuestion() }
                    ForEach(Array(game.questions.enumerated()), id: \.element.id) { i, q in
                        Button {
                            game.questionIndex = i
                        } label: {
                            HStack {
                                Text(q.prompt)
                                Spacer()
                                if i == game.questionIndex {
                                    Image(systemName: "checkmark").foregroundStyle(.green)
                                }
                            }
                        }
                    }
                }
                Section("Respuestas para la pregunta seleccionada") {
                    ForEach(game.currentQuestion.answers) { answer in
                        HStack {
                            Text(answer.text)
                            Spacer()
                            Text("\(answer.points) pts").foregroundStyle(.secondary)
                        }
                    }
                    TextField("Respuesta", text: $game.editorAnswer)
                    TextField("Puntos", text: $game.editorPoints).keyboardType(.numberPad)
                    Button("Agregar respuesta") { game.addAnswer() }
                }
            }
            .navigationTitle("Editor de juego")
            .toolbar { ToolbarItem(placement: .topBarTrailing) {
                Button("Listo") { showEditor = false }
            } }
        }.tint(.cyan)
    }

    private var settingsSheet: some View {
        NavigationStack {
            Form {
                Section("Partida") {
                    Button("Reiniciar marcadores") { game.resetScores() }
                    Button("Probar sonido") { game.play("score") }
                }
                Section("Acerca de") {
                    Text("100 Cristianos Dijeron · versión inicial")
                    Text("Los datos se guardan localmente en este iPhone.")
                }
            }
            .navigationTitle("Ajustes")
            .toolbar { ToolbarItem(placement: .topBarTrailing) {
                Button("Listo") { showSettings = false }
            } }
        }.tint(.cyan)
    }
}

struct NeonButton: ButtonStyle {
    var tint: Color = .cyan
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .black, design: .rounded))
            .foregroundStyle(tint)
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(tint.opacity(configuration.isPressed ? 0.28 : 0.12),
                        in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(tint.opacity(0.65), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}
