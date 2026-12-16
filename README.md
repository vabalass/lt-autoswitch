# lt-autoswitch

macOS login agent that switches the keyboard from Lithuanian to ABC after 20 seconds without typing `ą č ę ė į š ų ū ž`.

Typing one of those letters, or switching to Lithuanian, restarts the 20 seconds. Keystrokes are only checked against that letter set; nothing is stored or sent.

## Install

Needs the Xcode command line tools, and the Lithuanian and ABC layouts enabled.

```sh
./install.sh
```

Then enable **LTAutoSwitch** in System Settings > Privacy & Security > Input Monitoring. Reinstalling means granting this again.

- Log: `~/Library/Logs/lt-autoswitch.log`
- Uninstall: `./install.sh --uninstall`
- Change the delay: add `--seconds` and a number, as two separate strings, to `ProgramArguments` in `install.sh`, then reinstall.
- Change the layouts: edit the IDs at the top of `main.swift`.
