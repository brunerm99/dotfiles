pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property date now: clock.date ?? new Date()
    readonly property int localOffset: -now.getTimezoneOffset()
    // Changes once a day, so anything laid out by date rebuilds daily rather than every second.
    readonly property int dayKey: Math.floor((now.getTime() + localOffset * 60000) / 86400000)
    readonly property date today: {
        dayKey;
        const d = new Date();
        return new Date(d.getFullYear(), d.getMonth(), d.getDate());
    }

    // The instant shifted by a UTC offset in minutes: read the result through its UTC fields.
    function shifted(offsetMinutes) {
        return new Date(now.getTime() + offsetMinutes * 60000);
    }

    function pad(n) {
        return n < 10 ? "0" + n : "" + n;
    }

    function hhmm(d) {
        return pad(d.getUTCHours()) + ":" + pad(d.getUTCMinutes());
    }

    SystemClock {
        id: clock

        precision: SystemClock.Seconds
    }
}
