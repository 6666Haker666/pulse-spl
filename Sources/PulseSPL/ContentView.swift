import SwiftUI

private enum PulseStyle {
    static let red = Color(red: 1.0, green: 0.12, blue: 0.16)
    static let background = Color(red: 0.025, green: 0.025, blue: 0.03)
    static let panel = Color(red: 0.085, green: 0.085, blue: 0.095)
    static let muted = Color.white.opacity(0.52)
}

private enum AppTab: String, CaseIterable {
    case meter = "SPL METER"
    case generator = "GENERATOR"
    case settings = "SETTINGS"

    var icon: String {
        switch self {
        case .meter: return "waveform.path"
        case .generator: return "waveform"
        case .settings: return "slider.horizontal.3"
        }
    }
}

struct ContentView: View {
    @StateObject private var meter = SPLMeter()
    @StateObject private var generator = ToneGenerator()
    @State private var selectedTab: AppTab = .meter

    var body: some View {
        VStack(spacing: 0) {
            PulseHeader()
            Group {
                switch selectedTab {
                case .meter:
                    MeterScreen(meter: meter)
                case .generator:
                    GeneratorScreen(generator: generator)
                case .settings:
                    SettingsScreen(meter: meter)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            BottomNavigation(selectedTab: $selectedTab)
        }
        .background(PulseStyle.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

private struct PulseHeader: View {
    @State private var animate = false

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 9) {
                ZStack {
                    Circle().fill(PulseStyle.red.opacity(0.14)).frame(width: 34, height: 34)
                    Image(systemName: "waveform.path").font(.system(size: 17, weight: .bold)).foregroundStyle(PulseStyle.red)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("PULSE SOUND").font(.system(size: 17, weight: .black, design: .rounded)).tracking(2.2)
                    Text("SPL LAB  /  AUDIO TOOLS").font(.system(size: 8, weight: .bold, design: .monospaced)).tracking(2.1).foregroundStyle(PulseStyle.muted)
                }
                Spacer()
                Circle().fill(PulseStyle.red).frame(width: 6, height: 6)
                    .shadow(color: PulseStyle.red, radius: 7)
                Text("PULSE SPL").font(.system(size: 9, weight: .heavy, design: .monospaced)).tracking(1.2).foregroundStyle(.white.opacity(0.8))
            }
            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack {
                    Capsule().fill(PulseStyle.red.opacity(0.16)).frame(height: 2)
                    Canvas { context, size in
                        var path = Path()
                        path.move(to: CGPoint(x: 0, y: size.height / 2))
                        for x in stride(from: 0.0, through: Double(size.width), by: 2) {
                            let envelope = 0.15 + 0.85 * abs(sin(x / 37))
                            let wave = sin((x / 8) + (animate ? 1.2 : 0)) * 7 * envelope
                            path.addLine(to: CGPoint(x: CGFloat(x), y: CGFloat(Double(size.height / 2) + wave)))
                        }
                        context.stroke(path, with: .color(PulseStyle.red), lineWidth: 1.5)
                    }
                    .shadow(color: PulseStyle.red.opacity(0.9), radius: 4)
                    .frame(width: width, height: 19)
                }
            }
            .frame(height: 19)
        }
        .padding(.horizontal, 20)
        .padding(.top, 9)
        .padding(.bottom, 13)
        .background(Color.black.opacity(0.92))
        .overlay(alignment: .bottom) { Rectangle().fill(PulseStyle.red.opacity(0.42)).frame(height: 0.5) }
        .onAppear {
            withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: true)) { animate = true }
        }
    }
}

private struct MeterScreen: View {
    @ObservedObject var meter: SPLMeter

    private var displayValue: String {
        guard let value = meter.calibratedDB else { return "— — —" }
        return String(format: "%.1f", value)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack {
                    Label("LIVE MEASUREMENT", systemImage: "dot.radiowaves.left.and.right")
                        .font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1.2)
                        .foregroundStyle(PulseStyle.muted)
                    Spacer()
                    Text(meter.isRunning ? "● LIVE" : "● STANDBY")
                        .font(.system(size: 9, weight: .heavy, design: .monospaced))
                        .foregroundStyle(meter.isRunning ? PulseStyle.red : PulseStyle.muted)
                }
                .padding(.top, 22)

                VStack(spacing: 2) {
                    Text(displayValue)
                        .font(.system(size: 70, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.65)
                        .lineLimit(1)
                        .foregroundStyle(.white)
                        .shadow(color: PulseStyle.red.opacity(0.35), radius: 18)
                    Text(meter.calibratedDB == nil ? "dB SPL  •  NOT CALIBRATED" : "dB SPL")
                        .font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(2)
                        .foregroundStyle(meter.calibratedDB == nil ? PulseStyle.red : PulseStyle.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(
                    RoundedRectangle(cornerRadius: 22)
                        .fill(LinearGradient(colors: [Color(red: 0.15, green: 0.035, blue: 0.045), PulseStyle.panel], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(RoundedRectangle(cornerRadius: 22).stroke(PulseStyle.red.opacity(0.3), lineWidth: 1))
                )

                HStack(spacing: 12) {
                    MetricCard(title: "MAX RESULT", value: meter.maximumCalibratedDB.map { String(format: "%.1f dB", $0) } ?? "— — —", icon: "arrow.up.right")
                    MetricCard(title: "INPUT LEVEL", value: String(format: "%.1f dBFS", meter.dbFS), icon: "mic")
                }

                Button {
                    meter.isRunning ? meter.stop() : meter.start()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: meter.isRunning ? "stop.fill" : "waveform")
                        Text(meter.isRunning ? "STOP METER" : "START MEASUREMENT")
                    }
                    .font(.system(size: 12, weight: .black, design: .rounded)).tracking(1.4)
                    .frame(maxWidth: .infinity).padding(.vertical, 17)
                    .background(PulseStyle.red)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: PulseStyle.red.opacity(0.24), radius: 12, y: 5)
                }

                Button("RESET MAX RESULT") { meter.resetMaximum() }
                    .font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1.5)
                    .foregroundStyle(PulseStyle.muted)
                    .padding(.top, 1)

                Text(meter.calibratedDB == nil
                     ? "The microphone is showing raw dBFS. Calibrate with a reference sound level meter in Settings to display an estimated dB SPL."
                     : "Estimated sound pressure level. Accuracy depends on microphone response and calibration.")
                    .font(.system(size: 10)).foregroundStyle(PulseStyle.muted)
                    .multilineTextAlignment(.center).lineSpacing(3)
                    .padding(.horizontal, 8)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Image(systemName: icon).foregroundStyle(PulseStyle.red)
                Text(title).font(.system(size: 8, weight: .heavy, design: .monospaced)).tracking(1)
                    .foregroundStyle(PulseStyle.muted)
            }
            Text(value).font(.system(size: 17, weight: .bold, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .background(RoundedRectangle(cornerRadius: 15).fill(PulseStyle.panel).overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.white.opacity(0.06), lineWidth: 1)))
    }
}

private struct GeneratorScreen: View {
    @ObservedObject var generator: ToneGenerator

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ScreenHeading(title: "TONE GENERATOR", subtitle: "PRECISION AUDIO SIGNAL SOURCE")
                VStack(alignment: .leading, spacing: 15) {
                    HStack {
                        Text("FREQUENCY")
                        Spacer()
                        Text("\(Int(generator.frequency)) Hz").foregroundStyle(PulseStyle.red).font(.system(size: 20, weight: .black, design: .rounded)).monospacedDigit()
                    }
                    Slider(value: $generator.frequency, in: 10...20_000, onEditingChanged: { _ in generator.refreshTone() })
                        .tint(PulseStyle.red)
                    HStack {
                        Text("10 Hz")
                        Spacer()
                        Text("20 000 Hz")
                    }.font(.system(size: 9, weight: .medium, design: .monospaced)).foregroundStyle(PulseStyle.muted)
                    HStack(spacing: 8) {
                        ForEach([20.0, 30.0, 40.0, 50.0, 60.0, 80.0, 100.0], id: \.self) { value in
                            Button("\(Int(value))") {
                                generator.frequency = value
                                generator.refreshTone()
                            }
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .frame(maxWidth: .infinity).padding(.vertical, 9)
                            .background(generator.frequency == value ? PulseStyle.red.opacity(0.2) : Color.white.opacity(0.05))
                            .foregroundStyle(generator.frequency == value ? PulseStyle.red : .white.opacity(0.8))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
                .padding(17).background(PulseStyle.panel, in: RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 13) {
                    Text("WAVEFORM").font(.system(size: 9, weight: .heavy, design: .monospaced)).tracking(1.4).foregroundStyle(PulseStyle.muted)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                        ForEach(ToneWaveform.allCases) { wave in
                            Button {
                                generator.waveform = wave
                                generator.refreshTone()
                            } label: {
                                Text(wave.rawValue).font(.system(size: 10, weight: .heavy, design: .monospaced))
                                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                                    .background(generator.waveform == wave ? PulseStyle.red.opacity(0.2) : Color.white.opacity(0.045))
                                    .foregroundStyle(generator.waveform == wave ? PulseStyle.red : .white.opacity(0.8))
                                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(generator.waveform == wave ? PulseStyle.red.opacity(0.6) : Color.white.opacity(0.07), lineWidth: 1))
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                            }
                        }
                    }
                }
                .padding(17).background(PulseStyle.panel, in: RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("OUTPUT LEVEL")
                        Spacer()
                        Text("\(Int(generator.volume * 100))%").foregroundStyle(PulseStyle.red).fontWeight(.bold).monospacedDigit()
                    }
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    Slider(value: $generator.volume, in: 0...1, onEditingChanged: { _ in generator.refreshTone() }).tint(PulseStyle.red)
                }
                .padding(17).background(PulseStyle.panel, in: RoundedRectangle(cornerRadius: 16))

                Button {
                    generator.isPlaying ? generator.stop() : generator.start()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: generator.isPlaying ? "stop.fill" : "play.fill")
                        Text(generator.isPlaying ? "STOP SIGNAL" : "START GENERATOR")
                    }
                    .font(.system(size: 12, weight: .black, design: .rounded)).tracking(1.4)
                    .frame(maxWidth: .infinity).padding(.vertical, 17)
                    .background(generator.isPlaying ? Color.white.opacity(0.12) : PulseStyle.red)
                    .foregroundStyle(.white).clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Text("10 Hz–20 kHz is the digital generation range. Actual output depends on the iPhone speaker or connected audio equipment; the built-in speaker cannot reproduce deep bass accurately.")
                    .font(.system(size: 10)).foregroundStyle(PulseStyle.muted).lineSpacing(3)
            }
            .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 24)
        }
    }
}

private struct SettingsScreen: View {
    @ObservedObject var meter: SPLMeter
    @State private var referenceDB = 94.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ScreenHeading(title: "SETTINGS", subtitle: "CALIBRATION & HARDWARE")
                VStack(alignment: .leading, spacing: 14) {
                    Label("SPL CALIBRATION", systemImage: "slider.horizontal.3")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced)).tracking(1)
                    Text("Place the iPhone next to a trusted SPL meter in a steady sound field. Enter the reference reading, then calibrate.")
                        .font(.system(size: 11)).foregroundStyle(PulseStyle.muted).lineSpacing(3)
                    HStack {
                        Text("REFERENCE LEVEL")
                        Spacer()
                        Text("\(Int(referenceDB)) dB").foregroundStyle(PulseStyle.red).font(.system(size: 18, weight: .black, design: .rounded))
                    }.font(.system(size: 9, weight: .bold, design: .monospaced))
                    Slider(value: $referenceDB, in: 60...130, step: 1).tint(PulseStyle.red)
                    Button {
                        if meter.isRunning { meter.calibrate(referenceDB: referenceDB) }
                        else { meter.start() }
                    } label: {
                        Text(meter.isRunning ? "CALIBRATE NOW" : "START METER TO CALIBRATE")
                            .font(.system(size: 10, weight: .black, design: .monospaced)).tracking(1)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(PulseStyle.red).foregroundStyle(.white).clipShape(RoundedRectangle(cornerRadius: 11))
                    }
                    if let offset = meter.calibrationOffset {
                        Text("Calibration offset: \(String(format: "%.1f", offset)) dB")
                            .font(.system(size: 10, design: .monospaced)).foregroundStyle(PulseStyle.muted)
                        Button("RESET CALIBRATION") { meter.clearCalibration() }
                            .font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(PulseStyle.red)
                    } else {
                        Text("Not calibrated").font(.system(size: 10, design: .monospaced)).foregroundStyle(PulseStyle.red)
                    }
                }
                .padding(17).background(PulseStyle.panel, in: RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 10) {
                    Label("EXTERNAL EQUIPMENT", systemImage: "cable.connector")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced)).tracking(1)
                    Text("For serious SPL measurements, use a calibrated external measurement microphone or pressure sensor. The built-in iPhone microphone is not a certified SPL instrument.")
                        .font(.system(size: 11)).foregroundStyle(PulseStyle.muted).lineSpacing(3)
                }
                .padding(17).background(PulseStyle.panel, in: RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 8) {
                    Text("PULSE SPL").font(.system(size: 12, weight: .black, design: .rounded)).tracking(2)
                    Text("PULSE SOUND  •  BLACK / RED EDITION").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(PulseStyle.muted)
                    Text("Version 0.1.0 — initial development build").font(.system(size: 9, design: .monospaced)).foregroundStyle(PulseStyle.muted)
                }
                .padding(17).frame(maxWidth: .infinity, alignment: .leading)
                .background(PulseStyle.panel, in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 24)
        }
    }
}

private struct ScreenHeading: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 21, weight: .black, design: .rounded)).tracking(1.4)
            Text(subtitle).font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1.5).foregroundStyle(PulseStyle.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct BottomNavigation: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Button { selectedTab = tab } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.icon).font(.system(size: 17, weight: .semibold))
                        Text(tab.rawValue).font(.system(size: 8, weight: .heavy, design: .monospaced)).tracking(0.7)
                    }
                    .foregroundStyle(selectedTab == tab ? PulseStyle.red : PulseStyle.muted)
                    .frame(maxWidth: .infinity).padding(.top, 12).padding(.bottom, 9)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .background(Color.black.opacity(0.96))
        .overlay(alignment: .top) { Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5) }
    }
}
