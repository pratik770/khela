import SwiftUI
import AVFoundation

enum PlayMode: String, CaseIterable, Identifiable {
    case peekaboo = "Peekaboo"
    case words = "Words"
    case music = "Music"
    case sleepy = "Sleepy"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .peekaboo: return "pawprint.fill"
        case .words: return "square.grid.2x2.fill"
        case .music: return "music.note"
        case .sleepy: return "moon.stars.fill"
        }
    }
}

struct ContentView: View {
    @State private var currentMode: PlayMode = .peekaboo
    @State private var showParentMenu = false
    @State private var isPressingLock = false

    var body: some View {
        ZStack {
            // Active Play View
            Group {
                switch currentMode {
                case .peekaboo:
                    PeekabooView()
                case .words:
                    SoundboardView()
                case .music:
                    XylophoneView()
                case .sleepy:
                    SleepyTimeView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()

            // Hidden Parent Gate (top-right corner, 2-second long press)
            VStack {
                HStack {
                    Spacer()
                    ZStack {
                        Circle()
                            .fill(Color.black.opacity(isPressingLock ? 0.25 : 0.08))
                            .frame(width: 44, height: 44)
                        Image(systemName: "lock.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(currentMode == .sleepy ? .white.opacity(0.45) : .black.opacity(0.35))
                    }
                    .padding(.top, 52)
                    .padding(.trailing, 20)
                    .onLongPressGesture(minimumDuration: 2.0, pressing: { pressing in
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isPressingLock = pressing
                        }
                    }) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        showParentMenu = true
                    }
                }
                Spacer()
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showParentMenu) {
            ParentMenuView(currentMode: $currentMode, isPresented: $showParentMenu)
        }
    }
}

// MARK: - Helpers (Speech & Haptics)
final class SoundHelper {
    static let shared = SoundHelper()
    private let synthesizer = AVSpeechSynthesizer()
    private let audioEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private var isEngineRunning = false

    func speak(_ text: String, language: String = "en-US", rate: Float = 0.44) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: language)
        utterance.rate = rate
        utterance.pitchMultiplier = 1.15
        synthesizer.speak(utterance)
    }

    func playTone(frequency: Double, duration: Double = 0.45) {
        let sampleRate: Double = 44100
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }

        buffer.frameLength = frameCount
        let data = buffer.floatChannelData![0]

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            // Gentle attack and exponential decay for a soft marimba/xylophone sound
            let envelope = min(1.0, t / 0.015) * exp(-t * 5.0)
            let wave = sin(2.0 * .pi * frequency * t) * 0.6 + sin(2.0 * .pi * frequency * 2.0 * t) * 0.15
            data[i] = Float(wave * envelope * 0.5)
        }

        if !isEngineRunning {
            audioEngine.attach(playerNode)
            audioEngine.connect(playerNode, to: audioEngine.mainMixerNode, format: format)
            try? audioEngine.start()
            isEngineRunning = true
        }

        playerNode.stop()
        playerNode.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        playerNode.play()
    }

    func softTap() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }
}

// MARK: - 1. Peekaboo Animals
struct PeekabooItem {
    let emoji: String
    let english: String
    let nepali: String
    let soundText: String
    let bgColor: Color
}

struct PeekabooView: View {
    private let items: [PeekabooItem] = [
        .init(emoji: "🐮", english: "Cow", nepali: "गाई", soundText: "Cow! Moo!", bgColor: Color(red: 0.96, green: 0.94, blue: 0.86)),
        .init(emoji: "🐱", english: "Cat", nepali: "बिरालो", soundText: "Cat! Meow!", bgColor: Color(red: 0.95, green: 0.90, blue: 0.94)),
        .init(emoji: "🐶", english: "Dog", nepali: "कुकुर", soundText: "Dog! Woof woof!", bgColor: Color(red: 0.89, green: 0.94, blue: 0.96)),
        .init(emoji: "🦆", english: "Duck", nepali: "हाँस", soundText: "Duck! Quack quack!", bgColor: Color(red: 0.91, green: 0.96, blue: 0.89)),
        .init(emoji: "🦁", english: "Lion", nepali: "सिंह", soundText: "Lion! Roar!", bgColor: Color(red: 0.98, green: 0.92, blue: 0.84))
    ]

    @State private var index = 0
    @State private var isOpen = false
    @State private var scale: CGFloat = 1.0

    var body: some View {
        let item = items[index]
        ZStack {
            item.bgColor.ignoresSafeArea()

            VStack(spacing: 28) {
                if isOpen {
                    Text(item.emoji)
                        .font(.system(size: 160))
                        .scaleEffect(scale)
                        .transition(.scale.combined(with: .opacity))

                    VStack(spacing: 8) {
                        Text(item.english)
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                            .foregroundColor(Color(red: 0.25, green: 0.22, blue: 0.20))
                        Text(item.nepali)
                            .font(.system(size: 38, weight: .semibold, design: .rounded))
                            .foregroundColor(Color(red: 0.42, green: 0.37, blue: 0.33))
                    }
                    .transition(.opacity)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 42, style: .continuous)
                            .fill(Color(red: 0.72, green: 0.56, blue: 0.44))
                            .frame(width: 240, height: 260)
                            .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 8)
                        Text("🚪")
                            .font(.system(size: 110))
                    }
                    Text("Peekaboo!")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .foregroundColor(Color(red: 0.35, green: 0.30, blue: 0.25))
                }
            }
            .contentShape(Rectangle())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onTapGesture {
                SoundHelper.shared.softTap()
                withAnimation(.spring(response: 0.42, dampingFraction: 0.62)) {
                    if isOpen {
                        isOpen = false
                        index = (index + 1) % items.count
                    } else {
                        isOpen = true
                        scale = 1.12
                        SoundHelper.shared.speak(items[index].soundText)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                scale = 1.0
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 2. Everyday Soundboard (2x2 Grid)
struct WordCardItem: Identifiable {
    let id = UUID()
    let emoji: String
    let english: String
    let nepali: String
    let color: Color
}

struct SoundboardView: View {
    private let cards: [WordCardItem] = [
        .init(emoji: "⚽", english: "Ball", nepali: "भकुण्डो", color: Color(red: 0.99, green: 0.87, blue: 0.78)),
        .init(emoji: "🥛", english: "Milk", nepali: "दूध", color: Color(red: 0.86, green: 0.93, blue: 0.98)),
        .init(emoji: "🚗", english: "Car", nepali: "गाडी", color: Color(red: 0.88, green: 0.95, blue: 0.86)),
        .init(emoji: "🌸", english: "Flower", nepali: "फूल", color: Color(red: 0.97, green: 0.86, blue: 0.92))
    ]

    @State private var tappedId: UUID? = nil

    var body: some View {
        ZStack {
            Color(red: 0.98, green: 0.97, blue: 0.94).ignoresSafeArea()

            VStack(spacing: 22) {
                HStack(spacing: 22) {
                    cardButton(cards[0])
                    cardButton(cards[1])
                }
                HStack(spacing: 22) {
                    cardButton(cards[2])
                    cardButton(cards[3])
                }
            }
            .padding(24)
        }
    }

    private func cardButton(_ card: WordCardItem) -> some View {
        let isTapped = tappedId == card.id
        return VStack(spacing: 12) {
            Text(card.emoji)
                .font(.system(size: 82))
            Text(card.english)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(Color(red: 0.25, green: 0.22, blue: 0.20))
            Text(card.nepali)
                .font(.system(size: 24, weight: .medium, design: .rounded))
                .foregroundColor(Color(red: 0.42, green: 0.37, blue: 0.33))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(card.color)
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 5)
        .scaleEffect(isTapped ? 0.92 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.55), value: isTapped)
        .onTapGesture {
            SoundHelper.shared.softTap()
            SoundHelper.shared.speak(card.english)
            tappedId = card.id
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                tappedId = nil
            }
        }
    }
}

// MARK: - 3. Musical Tap Pad (Pentatonic Scale)
struct XylophoneView: View {
    private let bars: [(color: Color, freq: Double, label: String)] = [
        (Color(red: 0.95, green: 0.55, blue: 0.50), 261.63, "C"),
        (Color(red: 0.97, green: 0.78, blue: 0.45), 293.66, "D"),
        (Color(red: 0.56, green: 0.80, blue: 0.65), 329.63, "E"),
        (Color(red: 0.52, green: 0.72, blue: 0.92), 392.00, "G")
    ]

    @State private var activeIndex: Int? = nil

    var body: some View {
        ZStack {
            Color(red: 0.97, green: 0.96, blue: 0.93).ignoresSafeArea()

            VStack(spacing: 18) {
                ForEach(0..<bars.count, id: \.self) { i in
                    let bar = bars[i]
                    let isActive = activeIndex == i
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(bar.color)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .overlay(
                            Circle()
                                .fill(Color.white.opacity(isActive ? 0.45 : 0.18))
                                .frame(width: isActive ? 110 : 70, height: isActive ? 110 : 70)
                        )
                        .scaleEffect(isActive ? 0.95 : 1.0)
                        .shadow(color: bar.color.opacity(0.35), radius: 8, x: 0, y: 5)
                        .animation(.spring(response: 0.25, dampingFraction: 0.5), value: isActive)
                        .onTapGesture {
                            SoundHelper.shared.softTap()
                            SoundHelper.shared.playTone(frequency: bar.freq)
                            activeIndex = i
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                if activeIndex == i { activeIndex = nil }
                            }
                        }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 96)
            .padding(.bottom, 36)
        }
    }
}

// MARK: - 4. Sleepy Time (Wind-Down Ending)
struct SleepyTimeView: View {
    @State private var isNight = false

    var body: some View {
        ZStack {
            (isNight ? Color(red: 0.08, green: 0.10, blue: 0.22) : Color(red: 0.85, green: 0.93, blue: 0.98))
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 1.0), value: isNight)

            VStack(spacing: 30) {
                Text(isNight ? "🌙" : "☀️")
                    .font(.system(size: 150))
                    .scaleEffect(isNight ? 0.95 : 1.05)
                    .animation(.easeInOut(duration: 1.0), value: isNight)

                if isNight {
                    Text("✨   ⭐   ✨")
                        .font(.system(size: 42))
                        .transition(.opacity)
                }

                Text(isNight ? "Good night" : "Tap to sleep")
                    .font(.system(size: 36, weight: .semibold, design: .rounded))
                    .foregroundColor(isNight ? .white.opacity(0.85) : Color(red: 0.25, green: 0.30, blue: 0.38))
            }
            .contentShape(Rectangle())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onTapGesture {
                SoundHelper.shared.softTap()
                withAnimation(.easeInOut(duration: 0.9)) {
                    isNight.toggle()
                }
                SoundHelper.shared.speak(isNight ? "Good night. Sleepy time." : "Good morning!", rate: 0.38)
            }
        }
    }
}

// MARK: - Parent Menu (Behind 2-Second Long Press)
struct ParentMenuView: View {
    @Binding var currentMode: PlayMode
    @Binding var isPresented: Bool

    var body: some View {
        NavigationStack {
            List {
                Section("Play Mode") {
                    ForEach(PlayMode.allCases) { mode in
                        Button {
                            currentMode = mode
                            isPresented = false
                        } label: {
                            HStack {
                                Image(systemName: mode.icon)
                                    .foregroundColor(.accentColor)
                                    .frame(width: 28)
                                Text(mode.rawValue)
                                    .foregroundColor(.primary)
                                Spacer()
                                if currentMode == mode {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.accentColor)
                                }
                            }
                        }
                    }
                }

                Section("Guided Access Reminder") {
                    Text("Triple-click the side button on your iPhone to lock Khela in place so your child cannot switch apps.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Parent Controls")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { isPresented = false }
                }
            }
        }
        .presentationDetents([.medium])
    }
}