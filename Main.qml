import QtQuick.Window 2.15
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import HttpModule 1.0

Window {
    width: 520
    height: 600
    visible: true
    title: "天气查询"
    color: "#f0f2f5"

    NetworkManager {
        id: netManager

        onDataReady: {
            loading.visible = false
            listModel.clear()
            var item = data[0]
            listModel.append({
                temp: item.temp,
                wind: item.wind,
                time: item.time,
                status: item.status
            })
        }

        onRequestError: {
            loading.visible = false
            errorText.text = errorMsg
        }
    }

    BusyIndicator {
        id: loading
        anchors.centerIn: parent
        visible: false
    }

    // 错误提示（纯 anchors，无任何 margin）
    Text {
        id: errorText
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: "red"
        font.pixelSize: 14
    }

    // 城市按钮（底部布局）
    RowLayout {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12

        Button {
            text: "长沙"
            onClicked: {
                errorText.text = ""
                listModel.clear()
                loading.visible = true
                netManager.requestData(28.1941, 112.9798)
            }
        }
        Button {
            text: "北京"
            onClicked: {
                errorText.text = ""
                listModel.clear()
                loading.visible = true
                netManager.requestData(39.9042, 116.4074)
            }
        }
        Button {
            text: "上海"
            onClicked: {
                errorText.text = ""
                listModel.clear()
                loading.visible = true
                netManager.requestData(31.2304, 121.4737)
            }
        }
        Button {
            text: "广州"
            onClicked: {
                errorText.text = ""
                listModel.clear()
                loading.visible = true
                netManager.requestData(23.1291, 113.2644)
            }
        }
    }

    ListModel { id: listModel }

    // 列表（完全基础写法，无任何高级属性）
    ListView {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottomMargin: 100 // 这个是 ListView 自带的，一定支持
        model: listModel
        clip: true

        delegate: Rectangle {
            width: parent.width - 40
            height: 280
            color: "white"
            radius: 16
            anchors.horizontalCenter: parent.horizontalCenter

            Column {
                anchors.centerIn: parent
                spacing: 14

                Text {
                    text: "实时天气"
                    font.pixelSize: 26
                    font.bold: true
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "天气：" + status
                    font.pixelSize: 24
                    color: "#ff5722"
                    font.bold: true
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "温度：" + temp + " ℃"
                    font.pixelSize: 22
                    color: "#2196f3"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "风速：" + wind + " km/h"
                    font.pixelSize: 18
                    color: "#666"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "更新时间：" + time
                    font.pixelSize: 14
                    color: "#999"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
        }
    }
}
