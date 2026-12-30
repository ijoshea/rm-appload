import QtQuick 2.5
import QtQuick.Controls 2.5
import net.asivery.ApploadUtils

// Minimal Todoist client. Set `token` below to your API token
// (Todoist > Settings > Integrations > Developer). Don't commit a real token.
Rectangle {
    id: root
    anchors.fill: parent
    color: "white"

    property string token: "YOUR_TODOIST_API_TOKEN"
    property string api: "https://api.todoist.com/api/v1"
    property string status: ""

    signal close
    function unloading() {}

    ListModel { id: tasks }

    function request(method, path, body, cb) {
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status >= 200 && xhr.status < 300) {
                var data = null;
                try { data = JSON.parse(xhr.responseText); } catch (e) {}
                cb(data);
            } else {
                root.status = "Error " + xhr.status;
            }
        };
        xhr.open(method, api + path);
        xhr.setRequestHeader("Authorization", "Bearer " + token);
        if (body) xhr.setRequestHeader("Content-Type", "application/json");
        xhr.send(body ? JSON.stringify(body) : undefined);
    }

    function refresh() {
        status = "Loading...";
        request("GET", "/tasks/filter?query=" + encodeURIComponent("today | overdue"), null, function(data) {
            tasks.clear();
            var items = data && data.results ? data.results : (data || []);
            for (var i = 0; i < items.length; i++)
                tasks.append({ taskId: items[i].id, content: items[i].content });
            status = items.length + " tasks";
        });
    }

    function addTask(text) {
        if (!text) return;
        request("POST", "/tasks", { content: text }, function() { refresh(); });
    }

    function complete(id) {
        request("POST", "/tasks/" + id + "/close", null, function() { refresh(); });
    }

    Component.onCompleted: refresh()

    Row {
        id: header
        x: 30; y: 30
        width: parent.width - 60
        spacing: 20
        Text { text: "Todoist"; font.pointSize: 36; font.bold: true }
        Text { text: root.status; font.pointSize: 18; anchors.verticalCenter: parent.verticalCenter }
    }

    Rectangle {
        id: refreshBtn
        anchors { right: parent.right; top: parent.top; margins: 30 }
        width: 160; height: 70
        border.width: 2; border.color: "black"
        Text { anchors.centerIn: parent; text: "Refresh"; font.pointSize: 20 }
        MouseArea { anchors.fill: parent; onClicked: root.refresh() }
    }

    TextField {
        id: input
        anchors { left: parent.left; right: parent.right; top: header.bottom; margins: 30 }
        height: 80
        font.pointSize: 24
        placeholderText: "New task, press Enter to add"
        onAccepted: { root.addTask(text); text = ""; }
    }

    ListView {
        anchors { left: parent.left; right: parent.right; top: input.bottom; bottom: parent.bottom; margins: 30 }
        clip: true
        model: tasks
        delegate: Rectangle {
            width: ListView.view.width
            height: 100
            border.width: 1; border.color: "black"

            Rectangle {
                id: box
                x: 20; anchors.verticalCenter: parent.verticalCenter
                width: 50; height: 50
                border.width: 3; border.color: "black"
            }
            Text {
                anchors { left: box.right; leftMargin: 20; right: parent.right; verticalCenter: parent.verticalCenter }
                text: content
                font.pointSize: 22
                elide: Text.ElideRight
            }
            MouseArea { anchors.fill: parent; onClicked: root.complete(taskId) }
        }

        // Slow e-ink-friendly refresh while scrolling the list
        DisplayMethodArea {
            anchors.fill: parent
            displayMethod: DisplayMethodArea.Fast
        }
    }
}
