import SwiftUI
import CoreLocation
import CoreBluetooth

// Shared UUIDs (Must match the Mac exactly)
let serviceUUID = CBUUID(string: "9FA480E0-4967-4542-9390-D343DC5D04AE")
let characteristicUUID = CBUUID(string: "AF0BADB1-5B99-43CD-917A-A77BC549E3CC")

// MARK: - Bluetooth Broadcaster
class BLEBroadcaster: NSObject, CBPeripheralManagerDelegate {
    private var peripheralManager: CBPeripheralManager!
    private var transferCharacteristic: CBMutableCharacteristic!
    
    override init() {
        super.init()
        peripheralManager = CBPeripheralManager(delegate: self, queue: nil)
    }
    
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        print("📱 iPhone BLE State: \(peripheral.state.rawValue)")
        
        if peripheral.state == .poweredOn {
            print("📱 iPhone Bluetooth is ON. Setting up broadcast...")
            transferCharacteristic = CBMutableCharacteristic(
                type: characteristicUUID,
                properties: [.notify],
                value: nil,
                permissions: [.readable]
            )
            
            let service = CBMutableService(type: serviceUUID, primary: true)
            service.characteristics = [transferCharacteristic]
            
            peripheralManager.add(service)
            peripheralManager.startAdvertising([CBAdvertisementDataServiceUUIDsKey: [serviceUUID]])
        } else {
            print("📱 iPhone Bluetooth is NOT ready. It is in state: \(peripheral.state.rawValue)")
        }
    }
    
    func peripheralManagerDidStartAdvertising(_ peripheral: CBPeripheralManager, error: Error?) {
        if let error = error {
            print("📱❌ iPhone failed to advertise: \(error.localizedDescription)")
        } else {
            print("📱✅ iPhone is now actively broadcasting!")
        }
    }
    
    func broadcast(message: String) {
        guard peripheralManager.state == .poweredOn, let data = message.data(using: .utf8) else { return }
        // Sends the string to any Mac that is currently connected and listening
        peripheralManager.updateValue(data, for: transferCharacteristic, onSubscribedCentrals: nil)
    }
}

// MARK: - Location Manager
// MARK: - Location Manager
@Observable
class LocationTracker: NSObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    private let bleBroadcaster = BLEBroadcaster() // Add BLE Broadcaster
    private var timer: Timer?
    
    var recordedLocations: [String] = []
    
    // isRecording represents the user's intent (the Start/Stop button)
    var isRecording = false
    
    // isHardwareActive prevents duplicate timers from starting
    private var isHardwareActive = false
    
    var intervalInSeconds: Double = 5.0
    
    var allowBackgroundTracking = false {
        didSet {
            locationManager.allowsBackgroundLocationUpdates = allowBackgroundTracking
            locationManager.showsBackgroundLocationIndicator = allowBackgroundTracking
            
            if allowBackgroundTracking {
                locationManager.requestAlwaysAuthorization()
            }
        }
    }
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
        
        // Listen for the screen locking or app going to the home screen
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        
        // Listen for the app being opened again
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }
    
    func toggleRecording() {
        if isRecording {
            isRecording = false
            stopHardware()
        } else {
            isRecording = true
            startHardware()
        }
    }
    
    private func startHardware() {
        guard !isHardwareActive else { return }
        locationManager.startUpdatingLocation()
        isHardwareActive = true
        recordCurrentLocation()
        timer = Timer.scheduledTimer(withTimeInterval: intervalInSeconds, repeats: true) { [weak self] _ in
            self?.recordCurrentLocation()
        }
    }
    
    private func stopHardware() {
        locationManager.stopUpdatingLocation()
        timer?.invalidate()
        timer = nil
        isHardwareActive = false
    }
    
    @objc private func appDidEnterBackground() {
        // If the switch is OFF, immediately pause the timer and GPS
        if isRecording && !allowBackgroundTracking {
            let timestamp = Date().formatted(date: .omitted, time: .standard)
            recordedLocations.insert("[\(timestamp)] ⏸ Paused for background...", at: 0)
            stopHardware()
        }
    }
    
    @objc private func appWillEnterForeground() {
        // If they had the button turned ON, resume the timer and GPS
        if isRecording && !allowBackgroundTracking {
            let timestamp = Date().formatted(date: .omitted, time: .standard)
            recordedLocations.insert("[\(timestamp)] ▶️ Resumed in foreground...", at: 0)
            startHardware()
        }
    }
    
    private func recordCurrentLocation() {
        let timestamp = Date().formatted(date: .omitted, time: .standard)
        
        guard let location = locationManager.location else {
            recordedLocations.insert("[\(timestamp)] Waiting for GPS signal...", at: 0)
            return
        }
        
        let lat = String(format: "%.5f", location.coordinate.latitude)
        let lon = String(format: "%.5f", location.coordinate.longitude)
        let logEntry = "[\(timestamp)] Lat: \(lat) | Lon: \(lon)"
        
        // Update iPhone screen
        recordedLocations.insert(logEntry, at: 0)
        
        // Broadcast over Bluetooth to the Mac
        bleBroadcaster.broadcast(message: logEntry)
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
            recordedLocations.insert("Location access denied.", at: 0)
        }
    }
}

// MARK: - User Interface
struct ContentView: View {
    @State private var tracker = LocationTracker()
    
    var body: some View {
        VStack(spacing: 20) {
            Text("GPS Tracker (BLE)")
                .font(.largeTitle)
                .bold()
                .padding(.top)
            
            // NEW: Background Transmission Toggle
            Toggle("Enable Background Tracking", isOn: $tracker.allowBackgroundTracking)
                .padding(.horizontal)
                .tint(.blue)
            
            HStack {
                Text("Record every: \(Int(tracker.intervalInSeconds))s")
                    .font(.headline)
                Slider(value: $tracker.intervalInSeconds, in: 1...60, step: 1)
                    .disabled(tracker.isRecording)
            }
            .padding(.horizontal)
            
            Button(action: { tracker.toggleRecording() }) {
                Text(tracker.isRecording ? "Stop Recording" : "Start Recording")
                    .font(.title2)
                    .bold()
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(tracker.isRecording ? Color.red : Color.blue)
                    .cornerRadius(12)
            }
            .padding(.horizontal)
            
            List(tracker.recordedLocations, id: \.self) { locationData in
                Text(locationData)
                    .font(.system(.subheadline, design: .monospaced))
            }
            .listStyle(.plain)
        }
    }
}
