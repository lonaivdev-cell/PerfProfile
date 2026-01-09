import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    // Configuration
    property bool detailedView: false
    
    // Current values
    property int cpuTemp: 0
    property int gpuTemp: 0
    property int cpuUsage: 0
    property int gpuUsage: 0
    
    // Max values (reset on plasmashell restart)
    property int cpuTempMax: 0
    property int gpuTempMax: 0
    
    // Active profile
    property string activeProfile: "normal"
    
    // Home directory
    property string homeDir: StandardPaths.writableLocation(StandardPaths.HomeLocation)

    preferredRepresentation: fullRepresentation
    
    // Executable data source for running commands
    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        
        onNewData: function(source, data) {
            var stdout = data["stdout"].trim()
            
            if (source.includes("zenpower")) {
                var temp = parseInt(stdout) || 0
                root.cpuTemp = temp
                if (temp > root.cpuTempMax) root.cpuTempMax = temp
            } else if (source.includes("temperature.gpu")) {
                var temp = parseInt(stdout) || 0
                root.gpuTemp = temp
                if (temp > root.gpuTempMax) root.gpuTempMax = temp
            } else if (source.includes("utilization.gpu")) {
                root.gpuUsage = parseInt(stdout) || 0
            } else if (source.includes("active_profile")) {
                root.activeProfile = stdout || "normal"
            } else if (source.includes("/proc/stat")) {
                // Simple CPU usage calculation could go here
            }
            
            disconnectSource(source)
        }
    }
    
    // Timer to poll sensors
    Timer {
        id: pollTimer
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        
        onTriggered: {
            // CPU temp from zenpower
            executable.connectSource("sensors zenpower-pci-00c3 2>/dev/null | awk '/^Tctl:/{gsub(/[^0-9.]/, \"\", $2); printf \"%.0f\", $2}'")
            // GPU temp
            executable.connectSource("nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -cd '0-9'")
            // GPU usage
            executable.connectSource("nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -cd '0-9'")
            // Active profile
            executable.connectSource("cat ~/.cache/perfprofiles/active_profile 2>/dev/null || echo normal")
            // CPU usage (simple method)
            executable.connectSource("top -bn1 | grep 'Cpu(s)' | awk '{print int($2)}'")
        }
    }
    
    // Separate handler for CPU usage
    P5Support.DataSource {
        id: cpuExec
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            root.cpuUsage = parseInt(data["stdout"]) || 0
            disconnectSource(source)
        }
    }
    
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: cpuExec.connectSource("awk '/^cpu / {usage=100-($5*100/($2+$3+$4+$5+$6+$7+$8))} END {printf \"%.0f\", usage}' /proc/stat")
    }
    
    // Function to run profile script
    function setProfile(profile) {
        executable.connectSource("bash ~/.config/eww/perfprofiles/scripts/profile_" + profile + ".sh")
    }
    
    // Function to reset max temps
    function resetMaxTemps() {
        cpuTempMax = cpuTemp
        gpuTempMax = gpuTemp
    }

    fullRepresentation: ColumnLayout {
        id: mainLayout
        spacing: Kirigami.Units.smallSpacing
        
        Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        Layout.minimumHeight: root.detailedView ? Kirigami.Units.gridUnit * 8 : Kirigami.Units.gridUnit * 6
        Layout.preferredWidth: Kirigami.Units.gridUnit * 16
        Layout.preferredHeight: root.detailedView ? Kirigami.Units.gridUnit * 9 : Kirigami.Units.gridUnit * 7
        
        // Profile buttons row
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Kirigami.Units.smallSpacing
            
            Repeater {
                model: [
                    { name: "chill", label: "Chill", icon: "weather-cold" },
                    { name: "night", label: "Night", icon: "weather-clear-night" },
                    { name: "normal", label: "Normal", icon: "face-smile" },
                    { name: "high", label: "High", icon: "speedometer" },
                    { name: "overclock", label: "OC", icon: "flame" }
                ]
                
                delegate: QQC2.AbstractButton {
                    id: profileBtn
                    
                    implicitWidth: Kirigami.Units.gridUnit * 2.5
                    implicitHeight: Kirigami.Units.gridUnit * 2.8
                    
                    property bool isActive: root.activeProfile === modelData.name
                    
                    QQC2.ToolTip.text: modelData.label
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.delay: 500
                    
                    contentItem: ColumnLayout {
                        spacing: 2
                        
                        Kirigami.Icon {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: Kirigami.Units.iconSizes.smallMedium
                            implicitHeight: Kirigami.Units.iconSizes.smallMedium
                            source: modelData.icon
                            isMask: true
                            color: profileBtn.isActive ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                        }
                        
                        PlasmaComponents.Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.label
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            font.weight: profileBtn.isActive ? Font.Bold : Font.Normal
                            color: profileBtn.isActive ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                        }
                    }
                    
                    onClicked: root.setProfile(modelData.name)
                    
                    background: Rectangle {
                        radius: Kirigami.Units.smallSpacing
                        color: profileBtn.isActive ? Kirigami.Theme.highlightColor :
                               profileBtn.hovered ? Kirigami.Theme.hoverColor : "transparent"
                        opacity: profileBtn.isActive ? 0.2 : (profileBtn.hovered ? 0.1 : 0)
                        border.width: profileBtn.isActive ? 1 : 0
                        border.color: Kirigami.Theme.highlightColor
                    }
                }
            }
        }
        
        // Separator
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            color: Kirigami.Theme.textColor
            opacity: 0.2
        }
        
        // Stats display
        GridLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.rightMargin: Kirigami.Units.smallSpacing
            columns: root.detailedView ? 4 : 3
            rowSpacing: Kirigami.Units.smallSpacing
            columnSpacing: Kirigami.Units.largeSpacing
            
            // CPU row
            RowLayout {
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Icon {
                    implicitWidth: Kirigami.Units.iconSizes.small
                    implicitHeight: Kirigami.Units.iconSizes.small
                    source: "cpu"
                    isMask: true
                    color: Kirigami.Theme.textColor
                }
                PlasmaComponents.Label {
                    text: "CPU"
                    font.weight: Font.Medium
                }
            }
            
            PlasmaComponents.Label {
                visible: root.detailedView
                text: root.cpuUsage + "%"
                font.family: "monospace"
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: Kirigami.Units.gridUnit * 2.5
            }
            
            PlasmaComponents.Label {
                text: root.cpuTemp + "°C"
                font.family: "monospace"
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: Kirigami.Units.gridUnit * 2.5
                color: root.cpuTemp > 80 ? Kirigami.Theme.negativeTextColor :
                       root.cpuTemp > 65 ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.positiveTextColor
            }
            
            PlasmaComponents.Label {
                text: "max " + root.cpuTempMax + "°C"
                font.family: "monospace"
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: Kirigami.Units.gridUnit * 3.5
                opacity: 0.7
            }
            
            // GPU row
            RowLayout {
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Icon {
                    implicitWidth: Kirigami.Units.iconSizes.small
                    implicitHeight: Kirigami.Units.iconSizes.small
                    source: "freon-gpu-temperature"  // Common GPU icon, falls back gracefully
                    isMask: true
                    color: Kirigami.Theme.textColor
                }
                PlasmaComponents.Label {
                    text: "GPU"
                    font.weight: Font.Medium
                }
            }
            
            PlasmaComponents.Label {
                visible: root.detailedView
                text: root.gpuUsage + "%"
                font.family: "monospace"
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: Kirigami.Units.gridUnit * 2.5
            }
            
            PlasmaComponents.Label {
                text: root.gpuTemp + "°C"
                font.family: "monospace"
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: Kirigami.Units.gridUnit * 2.5
                color: root.gpuTemp > 80 ? Kirigami.Theme.negativeTextColor :
                       root.gpuTemp > 70 ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.positiveTextColor
            }
            
            PlasmaComponents.Label {
                text: "max " + root.gpuTempMax + "°C"
                font.family: "monospace"
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: Kirigami.Units.gridUnit * 3.5
                opacity: 0.7
            }
        }
        
        // Active profile indicator (detailed view only)
        PlasmaComponents.Label {
            visible: root.detailedView
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Kirigami.Units.smallSpacing
            text: "── " + root.activeProfile.charAt(0).toUpperCase() + root.activeProfile.slice(1) + " ──"
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            opacity: 0.6
        }
        
        // Spacer
        Item { Layout.fillHeight: true }
        
        // Bottom toolbar
        RowLayout {
            Layout.fillWidth: true
            
            // Toggle view button
            QQC2.ToolButton {
                icon.name: root.detailedView ? "view-list-icons" : "view-list-details"
                display: QQC2.AbstractButton.IconOnly
                QQC2.ToolTip.text: root.detailedView ? "Compact view" : "Detailed view"
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: 500
                onClicked: root.detailedView = !root.detailedView
            }
            
            Item { Layout.fillWidth: true }
            
            // Reset max button
            QQC2.ToolButton {
                icon.name: "view-refresh"
                display: QQC2.AbstractButton.IconOnly
                QQC2.ToolTip.text: "Reset max temperatures"
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: 500
                onClicked: root.resetMaxTemps()
            }
        }
    }
}
