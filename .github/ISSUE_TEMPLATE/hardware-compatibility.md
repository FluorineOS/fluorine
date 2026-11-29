---
name: Hardware compatibility report
about: Report how FluorineOS behaves on a specific machine
title: ""
labels: question
assignees: ""
---

## Machine

- Model: <!-- vendor and model number -->
- Firmware: <!-- UEFI version, Secure Boot state -->
- CPU: <!-- for example Intel Core i5-1135G7 -->
- GPU: <!-- integrated and discrete, with driver in use: i915, xe, amdgpu, nouveau -->
- RAM and storage: <!-- size and type -->
- FluorineOS version: <!-- installed or live medium -->

## What works

<!-- Check the subsystems you actually used, and say what you tested for each.
     Leave a line out if you did not test it. -->

- [ ] Display output and resolution
- [ ] Suspend and resume
- [ ] Wi-Fi
- [ ] Bluetooth
- [ ] Audio output and microphone
- [ ] Webcam
- [ ] Touchpad or touchscreen
- [ ] Panel and keyboard backlight
- [ ] External display

## What does not work

<!-- The symptom, and the command output that shows it. `flr-doctor` covers
     graphics, audio, backlight, and firmware state. -->

## Kernel and firmware messages

<!-- `journalctl -b -k | grep -iE 'firmware|error|fail'` is usually enough.
     Remove serial numbers and MAC addresses before pasting. -->

```text

```

## Would you be willing to test a fix

<!-- Yes or no. This is the only commitment the report asks for. -->
