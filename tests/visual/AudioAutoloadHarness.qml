import QtQuick
import Quickshell
import qs.components
import qs.core
import qs.modules.audio

ShellRoot {
    id: root

    property int motionStep: 0
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null
    readonly property var sampleEffects: ({
            loaded: true,
            state: "ready",
            busy: false,
            capability: {
                running: true
            },
            output: {
                presets: ["Music", "Night speakers", "Video call", "Flat", "Quiet room"],
                activePreset: "Music",
                activePresetKnown: true
            },
            input: {
                presets: ["Voice", "Studio", "Noise control"],
                activePreset: "Voice",
                activePresetKnown: true
            },
            control: {
                ready: true,
                autoloadSupported: true,
                autoload: {
                    output: [
                        {
                            device: "alsa_output.speakers",
                            description: "Desk speakers",
                            route: "Analog Stereo",
                            preset: "Music"
                        },
                        {
                            device: "alsa_output.headphones",
                            description: "Headphones",
                            route: "Analog Stereo",
                            preset: "Night speakers"
                        }
                    ],
                    input: [
                        {
                            device: "alsa_input.microphone",
                            description: "Studio microphone",
                            route: "Analog Stereo",
                            preset: "Voice"
                        }
                    ]
                }
            }
        })
    readonly property var sampleNodes: [
        {
            name: "alsa_output.speakers",
            displayName: "Desk speakers",
            role: "output-device",
            ready: true
        },
        {
            name: "alsa_output.headphones",
            displayName: "Headphones",
            role: "output-device",
            ready: true
        },
        {
            name: "alsa_input.microphone",
            displayName: "Studio microphone",
            role: "input-device",
            ready: true
        }
    ]

    Timer {
        running: Quickshell.env("QS_AUDIO_AUTOLOAD_MOTION") === "1"
        repeat: true
        interval: 700
        onTriggered: {
            if (root.motionStep === 0)
                autoloadList.selectedDeviceName = "alsa_output.headphones";
            else if (root.motionStep === 1)
                autoloadList.selectedDeviceName = "alsa_output.speakers";
            else
                stop();
            root.motionStep += 1;
        }
    }

    PanelWindow {
        screen: targetScreen
        anchors.top: true
        anchors.right: true
        implicitWidth: 650
        implicitHeight: 440
        color: "transparent"

        GlassCard {
            anchors.fill: parent
            backdropAvailable: false

            Column {
                anchors.fill: parent
                anchors.margins: Design.space24
                spacing: Design.space12

                Text {
                    width: parent.width
                    text: "Device presets"
                    color: Theme.textPrimary
                    font.family: Design.fontDisplay
                    font.pixelSize: Design.typeTitle
                }

                AudioAutoloadList {
                    id: autoloadList
                    width: parent.width
                    height: parent.height - 50
                    effects: sampleEffects
                    pipeline: Quickshell.env("QS_AUDIO_AUTOLOAD_VIEW") === "input" ? "input" : "output"
                    nodes: sampleNodes
                }
            }
        }
    }
}
