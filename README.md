# macos-mic-monitor

A Swift script that will loop your mic-input to your headphones, so you can hear your voice.

## Installation

```bash
# Install to $HOME/.local/bin (recommended)
curl -o ~/.local/bin/mic-monitor https://raw.githubusercontent.com/elia/macos-mic-monitor/main/macos-mic-monitor.swift
chmod +x ~/.local/bin/mic-monitor

# Or install to $HOME/bin
mkdir -p ~/bin
curl -o ~/bin/mic-monitor https://raw.githubusercontent.com/elia/macos-mic-monitor/main/macos-mic-monitor.swift
chmod +x ~/bin/mic-monitor
```

Make sure `~/.local/bin` or `~/bin` is in your PATH.

## Usage

```bash
mic-monitor start    # Start monitoring and keep running
mic-monitor stop     # Stop any running monitoring
mic-monitor status   # Check monitoring status
mic-monitor help     # Show help
```

### Available Commands (for interactive mode)

```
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
```
