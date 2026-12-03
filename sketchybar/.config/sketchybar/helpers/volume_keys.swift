// volume-keys: handles the volume up/down/mute keys itself so macOS never
// shows its volume pop-up. An event tap swallows the key presses and the
// volume is set on the default output device through CoreAudio; SketchyBar's
// volume item picks up the change. Devices without software volume (some
// HDMI/DisplayPort outputs) get the keys passed through to macOS.
// Option+Shift changes the volume in quarter steps, as macOS does.
//
// Needs Accessibility permission (System Settings > Privacy & Security).

import AppKit
import AudioToolbox
import CoreAudio

let keySoundUp = 0
let keySoundDown = 1
let keyMute = 7
let stateDown = 0x0a
let stateUp = 0x0b
let step: Float32 = 1.0 / 16.0

var tap: CFMachPort?
var swallowed = Set<Int>()

func defaultOutputDevice() -> AudioObjectID? {
  var device = AudioObjectID(0)
  var size = UInt32(MemoryLayout<AudioObjectID>.size)
  var address = AudioObjectPropertyAddress(
    mSelector: kAudioHardwarePropertyDefaultOutputDevice,
    mScope: kAudioObjectPropertyScopeGlobal,
    mElement: kAudioObjectPropertyElementMain)
  let status = AudioObjectGetPropertyData(
    AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
  return status == noErr && device != 0 ? device : nil
}

func outputAddress(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
  AudioObjectPropertyAddress(
    mSelector: selector,
    mScope: kAudioDevicePropertyScopeOutput,
    mElement: kAudioObjectPropertyElementMain)
}

func isSettable(_ device: AudioObjectID, _ selector: AudioObjectPropertySelector) -> Bool {
  var address = outputAddress(selector)
  var settable: DarwinBoolean = false
  guard AudioObjectHasProperty(device, &address) else { return false }
  return AudioObjectIsPropertySettable(device, &address, &settable) == noErr && settable.boolValue
}

func get<T: BitwiseCopyable>(_ device: AudioObjectID, _ selector: AudioObjectPropertySelector, _ initial: T) -> T? {
  var address = outputAddress(selector)
  var value = initial
  var size = UInt32(MemoryLayout<T>.size)
  return AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr ? value : nil
}

func set<T: BitwiseCopyable>(_ device: AudioObjectID, _ selector: AudioObjectPropertySelector, _ value: T) -> Bool {
  var address = outputAddress(selector)
  var value = value
  let size = UInt32(MemoryLayout<T>.size)
  return AudioObjectSetPropertyData(device, &address, 0, nil, size, &value) == noErr
}

/// Applies the key. Returns false when the device can't do it in software,
/// so the key goes to macOS instead.
func apply(key: Int, fine: Bool) -> Bool {
  guard let device = defaultOutputDevice() else { return false }
  let volume = kAudioHardwareServiceDeviceProperty_VirtualMainVolume
  let mute = kAudioDevicePropertyMute

  if key == keyMute {
    guard isSettable(device, mute), let muted: UInt32 = get(device, mute, 0) else { return false }
    return set(device, mute, UInt32(muted == 0 ? 1 : 0))
  }

  guard isSettable(device, volume), let current: Float32 = get(device, volume, 0) else { return false }
  let delta = fine ? step / 4 : step
  let grid = (current / delta).rounded()
  let target = min(1, max(0, (grid + (key == keySoundUp ? 1 : -1)) * delta))
  if isSettable(device, mute) { _ = set(device, mute, UInt32(target == 0 ? 1 : 0)) }
  return set(device, volume, target)
}

let callback: CGEventTapCallBack = { _, type, event, _ in
  let pass = Unmanaged.passUnretained(event)
  if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
    if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
    return pass
  }
  // NX_SYSDEFINED events with subtype 8 carry the media and volume keys.
  guard type.rawValue == 14, let ns = NSEvent(cgEvent: event), ns.subtype.rawValue == 8 else {
    return pass
  }
  let key = (ns.data1 & 0xffff_0000) >> 16
  let state = (ns.data1 & 0xff00) >> 8
  guard key == keySoundUp || key == keySoundDown || key == keyMute else { return pass }

  if state == stateUp {
    return swallowed.remove(key) != nil ? nil : pass
  }
  guard state == stateDown else { return pass }
  let fine = ns.modifierFlags.contains([.option, .shift])
  if apply(key: key, fine: fine) {
    swallowed.insert(key)
    return nil
  }
  return pass
}

let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
if !AXIsProcessTrustedWithOptions(prompt) {
  FileHandle.standardError.write("volume-keys: waiting for Accessibility permission\n".data(using: .utf8)!)
  while !AXIsProcessTrusted() { sleep(2) }
}

guard let created = CGEvent.tapCreate(
  tap: .cgSessionEventTap,
  place: .headInsertEventTap,
  options: .defaultTap,
  eventsOfInterest: CGEventMask(1 << 14),
  callback: callback,
  userInfo: nil)
else {
  FileHandle.standardError.write("volume-keys: could not create the event tap\n".data(using: .utf8)!)
  exit(1)
}
tap = created
let source = CFMachPortCreateRunLoopSource(nil, created, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
CGEvent.tapEnable(tap: created, enable: true)
CFRunLoopRun()
