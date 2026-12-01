pragma Singleton
import Quickshell
import Quickshell.Services.UPower
import QtQuick

// Battery state from UPower (event-driven).
Singleton {
    id: b
    readonly property var device: UPower.displayDevice
    readonly property bool present: device?.isLaptopBattery ?? false
    readonly property real level: { const p = device?.percentage ?? 0; return p > 1 ? p / 100 : p; }
    readonly property bool charging: device?.state === UPowerDeviceState.Charging
                                   || device?.state === UPowerDeviceState.FullyCharged
    readonly property bool low: present && !charging && level <= 0.15

    // low-battery omen: once when crossing 15%
    property bool warned: false
    function check() {
        if (low && !warned) { warned = true; Sfx.play("low"); }
        if (level > 0.2 || charging) warned = false;
    }
    onLowChanged: check()
    onLevelChanged: check()
}
