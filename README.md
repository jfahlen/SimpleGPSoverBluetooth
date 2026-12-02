# SimpleGPSoverBluetooth

<img src="SimpleGPSoverBluetooth/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="128" align="right" alt="App icon">

A small SwiftUI iOS app that reads the iPhone's GPS position on a fixed interval and broadcasts it over Bluetooth Low Energy (BLE) to a nearby listener, such as a Mac.

## Features

- Records latitude and longitude every 1–60 seconds (set with a slider).
- Shows a timestamped log of each fix on screen.
- Sends each fix as a BLE notification to any subscribed central.
- Can keep tracking in the background (optional toggle). With the toggle off, tracking pauses when the app leaves the foreground and resumes when it comes back.

## How it works

The iPhone acts as a BLE **peripheral**. It advertises one primary service with one notify-only characteristic:

| Item           | UUID                                   |
| -------------- | -------------------------------------- |
| Service        | `9FA480E0-4967-4542-9390-D343DC5D04AE` |
| Characteristic | `AF0BADB1-5B99-43CD-917A-A77BC549E3CC` |

Each notification payload is a UTF-8 string in this format:

```
[3:14:07 PM] Lat: 37.33182 | Lon: -122.03118
```

To receive fixes, a central (for example a Mac app using CoreBluetooth) should:

1. Scan for the service UUID.
2. Connect.
3. Discover the characteristic.
4. Subscribe to notifications on it.

The receiver has to use the same UUIDs as the app.

## Requirements

- Xcode with the iOS 26+ SDK
- A physical iPhone. The Simulator can't act as a BLE peripheral.

## Building and running

1. Open `SimpleGPSoverBluetooth.xcodeproj` in Xcode.
2. Set your development team and a unique bundle identifier under **Signing & Capabilities**.
3. Build and run on your iPhone.
4. Grant Location and Bluetooth permissions when prompted. If you turn on background tracking, choose **Always** for location access.
5. Tap **Start Recording**.

## Project layout

```
SimpleGPSoverBluetooth/
├── SimpleGPSoverBluetooth.swift   # App entry point
├── ContentView.swift              # BLEBroadcaster, LocationTracker, and the UI
├── Info.plist                     # Background modes
└── Assets.xcassets/               # App icon (light, dark, tinted) and accent color
make_icon.py                       # Regenerates the app icon PNGs (requires Pillow)
```

## Regenerating the icon

```sh
pip install pillow
python3 make_icon.py
```

The script writes `AppIcon.png`, `AppIcon-Dark.png`, and `AppIcon-Tinted.png` into the app icon set.
