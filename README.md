# macos-mic-monitor

A Swift script that will loop your mic-input to your headphones, so you can hear your voice.

## Installation

```bash
# Install to $HOME/.local/bin (recommended)
curl -o ~/.local/bin/mic-monitor https://raw.githubusercontent.com/elia/macos-mic-monitor/main/mic-monitor
chmod +x ~/.local/bin/mic-monitor

# Or install to $HOME/bin
mkdir -p ~/bin
curl -o ~/bin/mic-monitor https://raw.githubusercontent.com/elia/macos-mic-monitor/main/mic-monitor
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
