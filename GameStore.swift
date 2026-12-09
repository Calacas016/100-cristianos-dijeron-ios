import SwiftUI
import AVFoundation

struct Answer: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var points: Int
    var revealed = false
}

struct GameQuestion: Identifiable, Codable, Equatable {
    var id = UUID()
    var prompt: String
    var answers: [Answer]
}

struct SavedGame: Codable {
    var teams: [String]
    var scores: [Int]
    var activeTeam: Int
    var strikes: Int
    var multiplier: Int
    var roundAwarded: Bool
    var questions: [GameQuestion]
    var questionIndex: Int
    var soundEnabled: Bool
}

@MainActor
final class GameStore: ObservableObject {
    @Published var teams = ["Equipo Azul", "Equipo Rojo"]
    @Published var scores = [0, 0]
    @Published var activeTeam = 0
    @Published var strikes = 0
    @Published var multiplier = 1
    @Published var roundAwarded = false
    @Published var questions: [GameQuestion] = [
        GameQuestion(prompt: "Menciona algo que haces al comenzar el día.", answers: [
            Answer(text: "Orar", points: 32), Answer(text: "Desayunar", points: 24),
            Answer(text: "Leer la Biblia", points: 18), Answer(text: "Bañarme", points: 14),
            Answer(text: "Revisar el celular", points: 12)
        ]),
        GameQuestion(prompt: "Menciona un personaje bíblico muy conocido.", answers: [
            Answer(text: "Moisés", points: 30), Answer(text: "David", points: 25),
            Answer(text: "Noé", points: 20), Answer(text: "Pablo", points: 15),
            Answer(text: "Abraham", points: 10)
        ])
    ]
    @Published var questionIndex = 0
    @Published var soundEnabled = true
    @Published var showWinner = false
    @Published var editorPrompt = ""
    @Published var editorAnswer = ""
    @Published var editorPoints = "10"

    private let defaultsKey = "cien-cristianos-game-v1"
    private let audio = GameAudio()

    var currentQuestion: GameQuestion { questions[questionIndex] }
    var revealedPoints: Int {
        currentQuestion.answers.filter(\.revealed).reduce(0) { $0 + $1.points }
    }

    init() { load() }

    func reveal(_ id: UUID) {
        guard let i = currentQuestion.answers.firstIndex(where: { $0.id == id }),
              !currentQuestion.answers[i].revealed else { return }
        questions[questionIndex].answers[i].revealed = true
        save()
        play("reveal")
    }

    func revealNext() {
        guard let answer = currentQuestion.answers.first(where: { !$0.revealed }) else { return }
        reveal(answer.id)
    }

    func strike() {
        guard strikes < 3, !roundAwarded else { return }
        strikes += 1
        save()
        play("wrong")
    }

    func awardRound(to team: Int) {
        guard !roundAwarded else { return }
        scores[team] += revealedPoints * multiplier
        roundAwarded = true
        if scores[team] >= 300 {
            showWinner = true
            play("win")
        } else {
            play("score")
        }
        save()
    }

    func steal() { awardRound(to: 1 - activeTeam) }

    func nextQuestion() {
        guard !questions.isEmpty else { return }
        questionIndex = (questionIndex + 1) % questions.count
        for i in questions[questionIndex].answers.indices {
            questions[questionIndex].answers[i].revealed = false
        }
        strikes = 0
        multiplier = 1
        roundAwarded = false
        save()
    }

    func changeTurn() {
        activeTeam = 1 - activeTeam
        save()
    }

    func setTeam(_ index: Int, _ name: String) {
        teams[index] = name
        save()
    }

    func setMultiplier(_ value: Int) {
        multiplier = value
        save()
    }

    func addQuestion() {
        let prompt = editorPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        questions.append(GameQuestion(prompt: prompt, answers: []))
        questionIndex = questions.count - 1
        editorPrompt = ""
        save()
    }

    func addAnswer() {
        let text = editorAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let points = Int(editorPoints), points >= 0 else { return }
        questions[questionIndex].answers.append(Answer(text: text, points: points))
        editorAnswer = ""
        editorPoints = "10"
        save()
    }

    func toggleSound() {
        soundEnabled.toggle()
        save()
    }

    func play(_ sound: String) {
        if soundEnabled { audio.play(sound) }
    }

    func resetScores() {
        scores = [0, 0]
        strikes = 0
        roundAwarded = false
        showWinner = false
        save()
    }

    func save() {
        let state = SavedGame(teams: teams, scores: scores, activeTeam: activeTeam,
            strikes: strikes, multiplier: multiplier, roundAwarded: roundAwarded,
            questions: questions, questionIndex: questionIndex, soundEnabled: soundEnabled)
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: defaultsKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let state = try? JSONDecoder().decode(SavedGame.self, from: data) else { return }
        teams = state.teams
        scores = state.scores
        activeTeam = state.activeTeam
        strikes = state.strikes
        multiplier = state.multiplier
        roundAwarded = state.roundAwarded
        if !state.questions.isEmpty { questions = state.questions }
        questionIndex = min(state.questionIndex, questions.count - 1)
        soundEnabled = state.soundEnabled
    }
}

final class GameAudio {
    private var player: AVAudioPlayer?

    func play(_ kind: String) {
        let frequency: Double
        switch kind {
        case "wrong": frequency = 170
        case "win": frequency = 880
        case "score": frequency = 660
        default: frequency = 520
        }
        let duration = kind == "win" ? 0.35 : 0.12
        let sampleRate = 44100.0
        let sampleCount = Int(sampleRate * duration)
        var pcm = [Int16]()
        for n in 0..<sampleCount {
            let envelope = 1.0 - Double(n) / Double(sampleCount)
            let sample = sin(2 * Double.pi * frequency * Double(n) / sampleRate) * envelope * 0.28
            pcm.append(Int16(sample * Double(Int16.max)))
        }
        let pcmData = pcm.withUnsafeBufferPointer { Data(buffer: $0) }
        var wav = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { wav.append(contentsOf: $0) }
        }
        wav.append(contentsOf: Array("RIFF".utf8))
        append(UInt32(36 + pcmData.count))
        wav.append(contentsOf: Array("WAVEfmt ".utf8))
        append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
        append(UInt32(44100)); append(UInt32(88200)); append(UInt16(2)); append(UInt16(16))
        wav.append(contentsOf: Array("data".utf8))
        append(UInt32(pcmData.count))
        wav.append(pcmData)
        player = try? AVAudioPlayer(data: wav)
        player?.play()
    }
}
