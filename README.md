# PULSE SPL

**PULSE SOUND — SPL Meter & Tone Generator for iOS**

A standalone iOS app project for the PULSE SOUND brand. This repository is independent from the Pulse Sound Store project.

## Current prototype

- SwiftUI interface with a persistent animated PULSE SOUND header
- SPL Meter screen with live microphone input level, maximum hold, and a manual reference calibration workflow
- Tone Generator screen with sine, square, triangle, and sawtooth waveforms; 10 Hz–20 kHz frequency control and output level
- Settings screen for calibration and external measurement hardware notes
- Black and aggressive red visual identity

## Build

The project uses XcodeGen. On a Mac with Xcode installed:

1. Install XcodeGen: `brew install xcodegen`
2. In this repository folder, run: `xcodegen generate`
3. Open `PulseSPL.xcodeproj` in Xcode.
4. Select an iPhone simulator or connected iPhone and build.

This repository contains source code and project configuration; it is not yet a signed/installable iPhone app. A Mac or cloud macOS build service and Apple signing setup are required to produce an installable device build.

## Measurement notes

The built-in iPhone microphone reports a raw digital input level (dBFS). The app only displays an estimated dB SPL after the user calibrates it against a trusted reference meter. Microphone frequency response, automatic gain control, device model, and environment affect accuracy. It is not a certified SPL instrument. For serious car-audio SPL work, use a suitable calibrated external microphone or pressure sensor.

## Tone generator notes

The app creates digital audio tones. Actual acoustic output depends on the connected output hardware. The iPhone's built-in speaker cannot reproduce deep bass such as 10 Hz at meaningful sound pressure levels. Use suitable external audio equipment for low-frequency testing and keep volume low when connecting equipment.
