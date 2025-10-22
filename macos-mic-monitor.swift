#!/usr/bin/env swift

import Foundation
import AVFoundation
import AppKit

// MARK: - Extensions

extension Array {
    subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Audio Monitoring Engine

class MonitoringEngine {
    private var audioEngine: AVAudioEngine?
    private var isCurrentlyMonitoring = false

    // Simple audio effects
    private var equalizerUnit: AVAudioUnitEQ?
    private var reverbUnit: AVAudioUnitReverb?
    private var distortionUnit: AVAudioUnitDistortion?
    private var delayUnit: AVAudioUnitDelay?

    // Simple settings
    private var useEqualizer = false
    private var useReverb = false
    private var useDistortion = false
    private var useDelay = false
    private var masterVolume: Float = 1.0

    init() {
        self.audioEngine = AVAudioEngine()
        createAudioEffects()
    }

    private func createAudioEffects() {
        // Create simple audio effects
        equalizerUnit = AVAudioUnitEQ(numberOfBands: 3)
        reverbUnit = AVAudioUnitReverb()
        distortionUnit = AVAudioUnitDistortion()
        delayUnit = AVAudioUnitDelay()

        // Set up equalizer with basic settings
        if let equalizer = equalizerUnit {
            equalizer.bands[0].frequency = 100    // Bass
            equalizer.bands[0].gain = 0
            equalizer.bands[0].filterType = .lowShelf

            equalizer.bands[1].frequency = 1000   // Midrange
            equalizer.bands[1].gain = 0
            equalizer.bands[1].filterType = .parametric

            equalizer.bands[2].frequency = 10000  // Treble
            equalizer.bands[2].gain = 0
            equalizer.bands[2].filterType = .highShelf
        }

        // Set up reverb with a nice room sound
        reverbUnit?.loadFactoryPreset(.mediumRoom)
        reverbUnit?.wetDryMix = 0  // Start with no reverb

        // Set up delay for echo effect
        delayUnit?.delayTime = 0.3
        delayUnit?.feedback = 20
        delayUnit?.wetDryMix = 0   // Start with no delay

        // Set up distortion for creative effects
        distortionUnit?.loadFactoryPreset(.multiEcho1)
        distortionUnit?.wetDryMix = 0  // Start with no distortion
    }

    func setup() {
        guard let engine = audioEngine else { return }

        let inputNode = engine.inputNode
        let inputFormat = inputNode.inputFormat(forBus: 0)

        // Make stereo if input is mono, keep stereo if already stereo
        let channels: UInt32 = inputFormat.channelCount > 1 ? 2 : 1

        guard let audioFormat = AVAudioFormat(standardFormatWithSampleRate: inputFormat.sampleRate, channels: channels) else {
            print("Could not create audio format")
            return
        }

        // Attach effects to the engine (even if not used yet)
        if let equalizer = equalizerUnit { engine.attach(equalizer) }
        if let reverb = reverbUnit { engine.attach(reverb) }
        if let distortion = distortionUnit { engine.attach(distortion) }
        if let delay = delayUnit { engine.attach(delay) }

        // Build the audio effects chain
        buildEffectsChain(inputFormat: audioFormat)

        // Set initial volume
        engine.mainMixerNode.outputVolume = masterVolume

        printEngineInfo()
    }

    private func buildEffectsChain(inputFormat: AVAudioFormat) {
        guard let engine = audioEngine else { return }

        // Disconnect everything first
        engine.disconnectNodeInput(engine.mainMixerNode)

        // Start from input node
        var currentNode: AVAudioNode = engine.inputNode
        var currentFormat = inputFormat

        // Chain effects that are enabled, handling format conversions properly
        if useEqualizer, let equalizer = equalizerUnit {
            engine.connect(currentNode, to: equalizer, format: currentFormat)
            currentNode = equalizer
            // Effects typically output the same format they receive
            currentFormat = equalizer.outputFormat(forBus: 0)
        }

        if useReverb, let reverb = reverbUnit {
            // Use the current format from previous node
            engine.connect(currentNode, to: reverb, format: nil) // Let AVAudioEngine handle format
            currentNode = reverb
            currentFormat = reverb.outputFormat(forBus: 0)
        }

        if useDistortion, let distortion = distortionUnit {
            engine.connect(currentNode, to: distortion, format: nil) // Let AVAudioEngine handle format
            currentNode = distortion
            currentFormat = distortion.outputFormat(forBus: 0)
        }

        if useDelay, let delay = delayUnit {
            engine.connect(currentNode, to: delay, format: nil) // Let AVAudioEngine handle format
            currentNode = delay
            currentFormat = delay.outputFormat(forBus: 0)
        }

        // Connect final node to mixer, then mixer to output
        engine.connect(currentNode, to: engine.mainMixerNode, format: nil) // Let mixer handle format conversion
        engine.connect(engine.mainMixerNode, to: engine.outputNode, format: nil)

        let effectCount = [useEqualizer, useReverb, useDistortion, useDelay].filter { $0 }.count
        print("🔗 Audio chain rebuilt with \(effectCount) active effects")
    }

    private func printEngineInfo() {
        guard let engine = audioEngine else { return }

        print("\n=== Audio Engine Nodes ===")
        print("Attached nodes: \(engine.attachedNodes)")
        print("Main input node: \(engine.inputNode)")
        print("Main output node: \(engine.outputNode)")
        print("Main mixer node: \(engine.mainMixerNode)")

        // Print input node details
        let inputNode = engine.inputNode
        print("\n=== Input Node Details ===")
        print("Input node: \(inputNode)")
        print("Input format: \(inputNode.inputFormat(forBus: 0))")
        print("Output format: \(inputNode.outputFormat(forBus: 0))")

        // Print output node details
        let outputNode = engine.outputNode
        print("\n=== Output Node Details ===")
        print("Output node: \(outputNode)")
        print("Input format: \(outputNode.inputFormat(forBus: 0))")
        print("Output format: \(outputNode.outputFormat(forBus: 0))")

        // Print mixer node details
        let mixer = engine.mainMixerNode
        print("\n=== Mixer Node Details ===")
        print("Mixer node: \(mixer)")
        print("Output volume: \(mixer.outputVolume)")
        print("Next available input bus: \(mixer.nextAvailableInputBus)")

        for node in engine.attachedNodes {
            print("\n--- Node: \(node) ---")
            for i in 0..<node.numberOfInputs {
                let inputName = node.name(forInputBus: i) ?? "unnamed"
                print("input \(i) for node: \(inputName) - input format: \(node.inputFormat(forBus: i))")
            }
            for i in 0..<node.numberOfOutputs {
                let outputName = node.name(forOutputBus: i) ?? "unnamed"
                print("output \(i) for node: \(outputName) - output format: \(node.outputFormat(forBus: i))")
            }
        }
    }

    func startMonitoring() {
        guard let engine = audioEngine else { return }

        do {
            // Set mixer node volume to enable monitoring
            engine.mainMixerNode.outputVolume = 1.0

            print("🔧 Preparing audio engine...")
            engine.prepare()

            print("🚀 Starting audio engine...")
            try engine.start()

            isCurrentlyMonitoring = true
            print("✅ Engine is running: \(engine.isRunning)")
            print("🔊 Mixer output volume: \(engine.mainMixerNode.outputVolume)")

            // Check if we can hear by getting input level
            let inputNode = engine.inputNode
            print("� Input format: \(inputNode.outputFormat(forBus: 0))")
            print("🎵 Mixer input format (bus 0): \(engine.mainMixerNode.inputFormat(forBus: 0))")
            print("🎵 Mixer output format: \(engine.mainMixerNode.outputFormat(forBus: 0))")

        } catch {
            print("❌ Error starting audio engine: \(error)")
            exit(EXIT_FAILURE)
        }
    }

    func stopMonitoring() {
        guard let engine = audioEngine else { return }
        engine.stop()
        isCurrentlyMonitoring = false
    }

    func toggleMonitoring() -> Bool {
        if isMonitoring() {
            stopMonitoring()
        } else {
            startMonitoring()
        }
        return isMonitoring()
    }

    func isMonitoring() -> Bool {
        return audioEngine?.isRunning ?? false
    }

    func terminate() {
        guard let engine = audioEngine else { return }
        engine.stop()
        engine.reset()
        audioEngine = nil
    }

    // Simple effect controls that are easy to understand

    func turnOnEqualizer() {
        guard equalizerUnit != nil else { return }
        useEqualizer = true
        print("🎛️ Equalizer is now ON")
        rebuildChainIfMonitoring()
    }

    func turnOffEqualizer() {
        useEqualizer = false
        print("🎛️ Equalizer is now OFF")
        rebuildChainIfMonitoring()
    }

    func setBass(level: Float) {
        guard let equalizer = equalizerUnit else { return }
        let clampedLevel = max(-20.0, min(20.0, level))
        equalizer.bands[0].gain = clampedLevel
        print("🔊 Bass set to \(clampedLevel) dB")
    }

    func setMidrange(level: Float) {
        guard let equalizer = equalizerUnit else { return }
        let clampedLevel = max(-20.0, min(20.0, level))
        equalizer.bands[1].gain = clampedLevel
        print("🎵 Midrange set to \(clampedLevel) dB")
    }

    func setTreble(level: Float) {
        guard let equalizer = equalizerUnit else { return }
        let clampedLevel = max(-20.0, min(20.0, level))
        equalizer.bands[2].gain = clampedLevel
        print("✨ Treble set to \(clampedLevel) dB")
    }

    func turnOnReverb() {
        guard let reverb = reverbUnit else { return }
        useReverb = true
        reverb.wetDryMix = 30  // 30% reverb
        print("🏰 Reverb is now ON")
        rebuildChainIfMonitoring()
    }

    func turnOffReverb() {
        guard let reverb = reverbUnit else { return }
        useReverb = false
        reverb.wetDryMix = 0
        print("🏰 Reverb is now OFF")
        rebuildChainIfMonitoring()
    }

    func setReverbAmount(amount: Float) {
        guard let reverb = reverbUnit else { return }
        let clampedAmount = max(0.0, min(100.0, amount))
        reverb.wetDryMix = clampedAmount
        print("🏰 Reverb amount set to \(clampedAmount)%")
    }

    func turnOnDistortion() {
        guard let distortion = distortionUnit else { return }
        useDistortion = true
        distortion.wetDryMix = 50  // 50% distortion
        print("🎸 Distortion is now ON")
        rebuildChainIfMonitoring()
    }

    func turnOffDistortion() {
        guard let distortion = distortionUnit else { return }
        useDistortion = false
        distortion.wetDryMix = 0
        print("🎸 Distortion is now OFF")
        rebuildChainIfMonitoring()
    }

    func turnOnDelay() {
        guard let delay = delayUnit else { return }
        useDelay = true
        delay.wetDryMix = 25  // 25% delay
        print("⏰ Delay is now ON")
        rebuildChainIfMonitoring()
    }

    func turnOffDelay() {
        guard let delay = delayUnit else { return }
        useDelay = false
        delay.wetDryMix = 0
        print("⏰ Delay is now OFF")
        rebuildChainIfMonitoring()
    }

    func setVolume(level: Float) {
        let clampedLevel = max(0.0, min(2.0, level))
        masterVolume = clampedLevel
        audioEngine?.mainMixerNode.outputVolume = masterVolume
        print("🔊 Volume set to \(masterVolume)")
    }

    func showEffectsStatus() {
        print("\n=== Current Audio Effects ===")
        print("🎛️ Equalizer: \(useEqualizer ? "ON" : "OFF")")
        print("🏰 Reverb: \(useReverb ? "ON" : "OFF")")
        print("🎸 Distortion: \(useDistortion ? "ON" : "OFF")")
        print("⏰ Delay: \(useDelay ? "ON" : "OFF")")
        print("🔊 Volume: \(masterVolume)")
    }

    private func rebuildChainIfMonitoring() {
        // Only rebuild the chain if we're currently monitoring
        if isMonitoring(), let engine = audioEngine {
            let inputFormat = engine.inputNode.inputFormat(forBus: 0)
            let channels: UInt32 = inputFormat.channelCount > 1 ? 2 : 1

            if let audioFormat = AVAudioFormat(standardFormatWithSampleRate: inputFormat.sampleRate, channels: channels) {
                buildEffectsChain(inputFormat: audioFormat)
            }
        }
    }
}

// MARK: - Command Line Interface

class MonitorCLI {
    private let monitoringEngine = MonitoringEngine()
    private var shouldExit = false

    func run() {
        print("🎤 Audio Monitor - Swift CLI Version")
        print("====================================")

        monitoringEngine.setup()

        printHelp()

        // Main command loop
        while !shouldExit {
            print("\nmonitor> ", terminator: "")

            guard let input = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines) else {
                // EOF received (Ctrl+D), exit gracefully
                shouldExit = true
                print("\nReceived EOF, exiting...")
                break
            }

            handleCommand(input.lowercased())
        }

        cleanup()
    }

    private func handleCommand(_ command: String) {
        let parts = command.components(separatedBy: " ")
        let cmd = parts[0]

        switch cmd {
        case "start", "s":
            startMonitoring()
        case "stop", "x":
            stopMonitoring()
        case "toggle", "t":
            toggleMonitoring()
        case "status", "st":
            showStatus()
        case "effects":
            showEffectsStatus()
        case "bass":
            handleBassCommand(parts)
        case "mid", "midrange":
            handleMidCommand(parts)
        case "treble":
            handleTrebleCommand(parts)
        case "reverb":
            handleReverbCommand(parts)
        case "distortion":
            handleDistortionCommand(parts)
        case "delay":
            handleDelayCommand(parts)
        case "volume":
            handleVolumeCommand(parts)
        case "help", "h", "?":
            printHelp()
        case "quit", "exit", "q":
            shouldExit = true
        case "":
            // Empty input, do nothing
            break
        default:
            print("❌ Unknown command: '\(command)'. Type 'help' for available commands.")
        }
    }

    private func handleBassCommand(_ parts: [String]) {
        if parts.count == 1 {
            print("Current bass setting - use 'bass on', 'bass off', or 'bass 5.0' to set level")
        } else if parts.count == 2 {
            if parts[1] == "on" {
                monitoringEngine.turnOnEqualizer()
                monitoringEngine.setBass(level: 3.0)
            } else if parts[1] == "off" {
                monitoringEngine.setBass(level: 0.0)
            } else if let level = Float(parts[1]) {
                monitoringEngine.turnOnEqualizer()
                monitoringEngine.setBass(level: level)
            }
        }
    }

    private func handleMidCommand(_ parts: [String]) {
        if parts.count == 1 {
            print("Current midrange setting - use 'mid on', 'mid off', or 'mid 2.0' to set level")
        } else if parts.count == 2 {
            if parts[1] == "on" {
                monitoringEngine.turnOnEqualizer()
                monitoringEngine.setMidrange(level: 2.0)
            } else if parts[1] == "off" {
                monitoringEngine.setMidrange(level: 0.0)
            } else if let level = Float(parts[1]) {
                monitoringEngine.turnOnEqualizer()
                monitoringEngine.setMidrange(level: level)
            }
        }
    }

    private func handleTrebleCommand(_ parts: [String]) {
        if parts.count == 1 {
            print("Current treble setting - use 'treble on', 'treble off', or 'treble 4.0' to set level")
        } else if parts.count == 2 {
            if parts[1] == "on" {
                monitoringEngine.turnOnEqualizer()
                monitoringEngine.setTreble(level: 3.0)
            } else if parts[1] == "off" {
                monitoringEngine.setTreble(level: 0.0)
            } else if let level = Float(parts[1]) {
                monitoringEngine.turnOnEqualizer()
                monitoringEngine.setTreble(level: level)
            }
        }
    }

    private func handleReverbCommand(_ parts: [String]) {
        if parts.count == 1 {
            print("Current reverb setting - use 'reverb on', 'reverb off', or 'reverb 50' to set amount")
        } else if parts.count == 2 {
            if parts[1] == "on" {
                monitoringEngine.turnOnReverb()
            } else if parts[1] == "off" {
                monitoringEngine.turnOffReverb()
            } else if let amount = Float(parts[1]) {
                monitoringEngine.setReverbAmount(amount: amount)
            }
        }
    }

    private func handleDistortionCommand(_ parts: [String]) {
        if parts.count == 1 {
            print("Current distortion setting - use 'distortion on' or 'distortion off'")
        } else if parts.count == 2 {
            if parts[1] == "on" {
                monitoringEngine.turnOnDistortion()
            } else if parts[1] == "off" {
                monitoringEngine.turnOffDistortion()
            }
        }
    }

    private func handleDelayCommand(_ parts: [String]) {
        if parts.count == 1 {
            print("Current delay setting - use 'delay on' or 'delay off'")
        } else if parts.count == 2 {
            if parts[1] == "on" {
                monitoringEngine.turnOnDelay()
            } else if parts[1] == "off" {
                monitoringEngine.turnOffDelay()
            }
        }
    }

    private func handleVolumeCommand(_ parts: [String]) {
        if parts.count == 1 {
            print("Current volume - use 'volume 1.0' to set level (0.0 to 2.0)")
        } else if parts.count == 2, let level = Float(parts[1]) {
            monitoringEngine.setVolume(level: level)
        }
    }

    private func startMonitoring() {
        if monitoringEngine.isMonitoring() {
            print("⚠️  Monitoring is already active")
        } else {
            monitoringEngine.startMonitoring()
            print("🔴 Monitoring started")
        }
    }

    private func stopMonitoring() {
        if !monitoringEngine.isMonitoring() {
            print("⚠️  Monitoring is not active")
        } else {
            monitoringEngine.stopMonitoring()
            print("⚫ Monitoring stopped")
        }
    }

    private func toggleMonitoring() {
        let isNowMonitoring = monitoringEngine.toggleMonitoring()
        let status = isNowMonitoring ? "🔴 started" : "⚫ stopped"
        print("🔄 Monitoring toggled - now \(status)")
    }

    private func showStatus() {
        let status = monitoringEngine.isMonitoring() ? "🔴 ACTIVE" : "⚫ INACTIVE"
        print("📊 Monitoring status: \(status)")
    }

    private func showEffectsStatus() {
        monitoringEngine.showEffectsStatus()
    }

    private func printHelp() {
        print("""

        Available Commands (simple and readable):
        =========================================
        Basic Controls:
        start             - Start audio monitoring
        stop              - Stop audio monitoring
        toggle            - Toggle monitoring on/off
        status            - Show monitoring status
        effects           - Show current effects

        Audio Effects:
        bass on           - Turn on bass boost
        bass off          - Turn off bass boost
        bass 5.0          - Set bass level (-20 to +20)

        mid on            - Turn on midrange boost
        mid off           - Turn off midrange boost
        mid 3.0           - Set midrange level (-20 to +20)

        treble on         - Turn on treble boost
        treble off        - Turn off treble boost
        treble 4.0        - Set treble level (-20 to +20)

        reverb on         - Turn on room reverb
        reverb off        - Turn off reverb
        reverb 50         - Set reverb amount (0 to 100)

        distortion on     - Turn on distortion effect
        distortion off    - Turn off distortion

        delay on          - Turn on echo delay
        delay off         - Turn off delay

        volume 1.5        - Set master volume (0.0 to 2.0)

        System:
        help              - Show this help
        quit              - Exit the program

        Examples:
        > bass 6          # Boost bass by 6dB
        > reverb 30       # Set reverb to 30%
        > volume 1.2      # Increase volume to 120%

        """)
    }

    private func cleanup() {
        print("\n🧹 Cleaning up...")
        monitoringEngine.terminate()
        print("👋 Goodbye!")
    }
}

// MARK: - Signal Handling

var shouldExitGlobal = false

func handleSignal(signal: Int32) {
    print("\n\n🛑 Received signal \(signal)...")
    shouldExitGlobal = true
}

class SignalHandler {
    static func setup() {
        signal(SIGINT, handleSignal)
        signal(SIGTERM, handleSignal)
    }
}// MARK: - Main Entry Point

func main() {
    let cli = MonitorCLI()

    // Setup signal handling for graceful shutdown
    SignalHandler.setup()

    // Check for command line arguments
    let arguments = CommandLine.arguments
    if arguments.count > 1 {
        let command = arguments[1].lowercased()

        switch command {
        case "--help", "-h", "help":
            print("""
            🎤 Audio Monitor - Swift CLI Version

            Usage: monitor [command]

            Commands:
                start    - Start monitoring and keep running
                stop     - Stop any running monitoring
                status   - Check monitoring status
                help     - Show this help

            If no command is provided, starts interactive mode.
            """)
            return

        case "start":
            let engine = MonitoringEngine()
            engine.setup()
            engine.startMonitoring()
            print("🔴 Audio monitoring started. Press Ctrl+C to stop.")

            // Keep running until interrupted
            while !shouldExitGlobal {
                usleep(100000) // Sleep for 0.1 seconds
            }

            engine.terminate()
            print("\n⚫ Monitoring stopped.")
            return

        case "status":
            // Note: This won't work as expected since we can't check another process's state
            print("📊 To check status, use interactive mode by running 'monitor' without arguments")
            return

        default:
            print("❌ Unknown command: '\(command)'. Use --help for usage information.")
            return
        }
    }

    // Start interactive mode
    cli.run()
}// Run the program
main()
