// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../theme"

Rectangle {
    id: root
    required property string selectedResource
    required property var flowController
    required property var timelineModel
    required property var sessionStore
    required property var contextStore
    required property var protoFileStore
    required property var certificateStore
    required property var grpcController
    required property var restController
    required property var webSocketController

    signal closeRequested()

    color: Colors.surface
    border.color: Colors.border
    border.width: 1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: root.selectedResource
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: Colors.textPrimary
            }
            Item { Layout.fillWidth: true }
            SimpleAppButton {
                Layout.preferredWidth: 76
                text: "Close"
                variant: SimpleAppButton.Variant.Secondary
                onClicked: root.closeRequested()
            }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: resourceIndex(root.selectedResource)

            SessionsResource {
                sessionStore: root.sessionStore
                flowController: root.flowController
                timelineModel: root.timelineModel
            }
            ContextsResource {
                contextStore: root.contextStore
            }
            ProtoFilesResource {
                protoFileStore: root.protoFileStore
                grpcController: root.grpcController
            }
            CertificatesResource {
                certificateStore: root.certificateStore
                restController: root.restController
                grpcController: root.grpcController
                webSocketController: root.webSocketController
            }
        }
    }

    function resourceIndex(resource) {
        if (resource === "Contexts") return 1
        if (resource === "Proto Files") return 2
        if (resource === "Certificates") return 3
        return 0
    }
}
