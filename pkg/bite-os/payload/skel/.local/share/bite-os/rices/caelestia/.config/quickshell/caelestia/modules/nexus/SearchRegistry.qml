pragma Singleton

import QtQuick

QtObject {
    id: root

    readonly property int bitePage: PageRegistry.pages.findIndex(p => p.icon === "swap_horiz")
    readonly property list<var> bite: [
        {
            label: qsTr("Swap desktop"),
            description: qsTr("Switch between caelestia and serpantinum"),
            words: "rice shell change serpantinum caelestia dots",
            sub: 0
        },
        {
            label: qsTr("BITE-OS style"),
            description: qsTr("Effects, lock screen and hacker mode"),
            words: "glitch effects animation preview",
            sub: 4
        },
        {
            label: qsTr("Lock screen"),
            description: qsTr("Matrix, Dedsec or plain"),
            words: "lockscreen rain login",
            sub: 4,
            fold: "lock"
        },
        {
            label: qsTr("Unlock effect"),
            description: qsTr("How the lock screen opens"),
            words: "shatter random crt unlock animation",
            sub: 4,
            fold: "unlock"
        },
        {
            label: qsTr("Notification effect"),
            description: qsTr("Glitch, Bite, Slice, Static or Pixel"),
            words: "notifications popup animation",
            sub: 4,
            fold: "notif"
        },
        {
            label: qsTr("Effect speed"),
            description: qsTr("Slow, normal or fast"),
            words: "notifications unlock animation",
            sub: 4
        },
        {
            label: qsTr("Glitch"),
            description: qsTr("How strong the effects are"),
            words: "intensity loud subtle off",
            sub: 4
        },
        {
            label: qsTr("More effects"),
            description: qsTr("The optional bitefx pack"),
            words: "bite toys pack extra fangs vhs burn melt shatter warp circuit glass",
            sub: 4
        },
        {
            label: qsTr("Hold power buttons"),
            description: qsTr("Hold to shut down or log out"),
            words: "power menu session hold",
            sub: 4
        },
        {
            label: qsTr("Hacker mode"),
            description: qsTr("Colours, cursor and what happens"),
            words: "super b hack terminal skull dedsec",
            sub: 5
        },
        {
            label: qsTr("Save & go back"),
            description: qsTr("Save your desktop, or go back to an older save"),
            words: "vault rice backup restore undo",
            sub: 1
        },
        {
            label: qsTr("Auto saves"),
            description: qsTr("Copies made for you every time you switch"),
            words: "backup restore rice",
            sub: 2
        },
        {
            label: qsTr("Share my look"),
            description: qsTr("Send your look to someone, or try theirs"),
            words: "rice theme export file",
            sub: 3
        },
        {
            label: qsTr("Download a look"),
            description: qsTr("Get a look from a link"),
            words: "rice theme import url",
            sub: 3
        }
    ]

    function find(text: string): var {
        const asked = text.toLowerCase().replace(/-/g, "").split(/\s+/).filter(w => w);
        if (!asked.length)
            return [];
        const all = PageRegistry.pages.map((p, i) => ({
                    label: p.label,
                    description: p.description,
                    icon: p.icon,
                    words: "",
                    page: i,
                    sub: 0
                })).concat(bite.map(b => ({
                    label: b.label,
                    description: b.description,
                    icon: PageRegistry.pages[bitePage].icon,
                    words: "bite bite-os " + b.words,
                    page: bitePage,
                    sub: b.sub,
                    fold: b.fold
                })));
        const score = e => {
            const name = e.label.toLowerCase().replace(/-/g, "");
            const rest = `${name} ${e.description} ${e.words}`.toLowerCase().replace(/-/g, "");
            if (!asked.every(w => rest.includes(w)))
                return 0;
            return name.startsWith(asked[0]) ? 3 : name.includes(asked[0]) ? 2 : 1;
        };
        return all.map(e => [score(e), e]).filter(e => e[0]).sort((a, b) => b[0] - a[0]).map(e => e[1]);
    }
}
