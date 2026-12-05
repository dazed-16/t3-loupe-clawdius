import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Ui as Ui
import "../lib/IslandModel.js" as Island
import "../lib/Pets.js" as Pets

// A compact view of active subagents from the shell rows already in memory.
Item {
  id: root
  property QtObject palette
  property var service: null
  property bool active: true
  property string animationPack: "classic"
  property bool reduceMotion: false
  property int selection: 0
  property string selectionKey: ""
  property bool managingPets: false
  property string petLink: ""
  property int petScope: 0
  property int petCursor: 0
  property string petSelectionKey: "clawd"
  signal threadRequested(string envId, string threadId)

  readonly property var agents: service ? Island.agents(service.rows || [], service.environments || [], service.details || ({})) : []
  readonly property var selectedAgent: agents[selection] || null
  readonly property var installedPets: service ? service.petFiles || [] : []
  readonly property var selectedPets: service ? service.selectedPets || [] : []
  readonly property var petProviders: ["", "codex", "claude"]
  readonly property string petProvider: petProviders[petScope]
  readonly property var providerPets: service ? service.providerPets || ({}) : ({})
  readonly property var petChoices: {
    var choices = Pets.choices(installedPets)
    return petProvider ? [{ id: "auto", label: qsTr("Auto"), installed: true }].concat(
      choices.filter(function(pet) { return pet.installed })) : choices
  }
  readonly property string providerChoice: Pets.providerChoice(petProvider, providerPets, installedPets)
  implicitHeight: Math.max(Style.space(86), content.implicitHeight)

  function changePet(choice) {
    if (!choice || !service) return
    petSelectionKey = choice.id
    if (petProvider) service.setProviderPet(petProvider, choice.id)
    else if (choice.installed) service.toggleAgentPet(choice.id)
    else service.downloadPet(choice.id)
  }

  onPetChoicesChanged: {
    var index = petChoices.findIndex(function(pet) { return pet.id === petSelectionKey })
    petCursor = index >= 0 ? index : 0
  }
  onAgentsChanged: {
    var existing = agents.findIndex(function(agent) { return agent.key === selectionKey })
    selection = existing >= 0 ? existing : Math.max(0, Math.min(selection, agents.length - 1))
    selectionKey = agents[selection] ? agents[selection].key : ""
  }
  onSelectionKeyChanged: requestDelay.restart()
  onActiveChanged: if (active) requestDelay.restart()

  Timer {
    id: requestDelay
    interval: 180
    onTriggered: {
      var selected = root.selectedAgent
      if (root.active && selected && selected.openable && root.service)
        root.service.requestDetail(selected.envId, selected.id)
    }
  }

  function select(index) {
    selection = index
    selectionKey = agents[index] ? agents[index].key : ""
  }

  function handleKey(key) {
    if (key === Qt.Key_P && service && typeof service.toggleAgentPet === "function") {
      managingPets = !managingPets
      return true
    }
    if (managingPets) {
      if (key === Qt.Key_Tab && petLinkField.visible) {
        petLinkField.forceActiveFocus()
        return true
      }
      if (key === Qt.Key_Escape) { managingPets = false; return true }
      if ((key === Qt.Key_Left || key === Qt.Key_Right) && typeof service.setProviderPet === "function") {
        var step = key === Qt.Key_Right ? 1 : -1
        petScope = (petScope + step + petProviders.length) % petProviders.length
        return true
      }
      if (key === Qt.Key_Up || key === Qt.Key_Down) {
        petCursor = Math.max(0, Math.min(petChoices.length - 1, petCursor + (key === Qt.Key_Down ? 1 : -1)))
        petSelectionKey = petChoices[petCursor].id
        var item = petEntries.itemAt(petCursor)
        var flick = petScroll.contentItem
        if (item && item.y < flick.contentY) flick.contentY = item.y
        if (item && item.y + item.height > flick.contentY + petScroll.height)
          flick.contentY = item.y + item.height - petScroll.height
        return true
      }
      if (key === Qt.Key_Return || key === Qt.Key_Enter) {
        changePet(petChoices[petCursor])
        return true
      }
      return false
    }
    if (!agents.length) return false
    if (key === Qt.Key_Up) { select(Math.max(0, selection - 1)); ensureVisible(); return true }
    if (key === Qt.Key_Down) { select(Math.min(agents.length - 1, selection + 1)); ensureVisible(); return true }
    if (key === Qt.Key_Return || key === Qt.Key_Enter) {
      var item = agents[selection]
      if (item && item.openable) threadRequested(item.envId, item.id)
      return true
    }
    return false
  }
  function ensureVisible() {
    var item = entries.itemAt(selection)
    if (item) {
      if (item.y < scroll.contentItem.contentY) scroll.contentItem.contentY = item.y
      else if (item.y + item.height > scroll.contentItem.contentY + scroll.height)
        scroll.contentItem.contentY = item.y + item.height - scroll.height
    }
  }

  Column {
    id: content
    width: parent.width
    spacing: Style.space(10)
    Ui.Button {
      visible: root.service !== null && typeof root.service.toggleAgentPet === "function"
      text: root.managingPets ? qsTr("Back to agents") : qsTr("Pets")
      foreground: root.palette.strong
      accent: root.palette.focus
      fontFamily: root.palette.uiFamily
      fontSize: Typo.bodySmall
      bordered: true
      onClicked: root.managingPets = !root.managingPets
    }
    Row {
      visible: root.managingPets && root.service !== null && typeof root.service.setProviderPet === "function"
      spacing: Style.space(6)
      Repeater {
        model: [qsTr("Rotation"), qsTr("Codex"), qsTr("Claude")]
        delegate: Ui.Button {
          required property string modelData
          required property int index
          text: modelData
          foreground: root.palette.strong
          accent: root.palette.focus
          fontFamily: root.palette.uiFamily
          fontSize: Typo.bodySmall
          bordered: true
          Accessible.checkable: true
          Accessible.checked: index === root.petScope
          opacity: index === root.petScope ? 1 : 0.72
          onClicked: root.petScope = index
        }
      }
    }
    Row {
      width: parent.width
      visible: root.managingPets && root.service !== null && typeof root.service.installPetLink === "function"
      spacing: Style.space(6)
      FilterField {
        id: petLinkField
        width: Math.max(0, parent.width - installLink.width - parent.spacing)
        height: installLink.height
        activeFocusOnTab: true
        text: root.petLink
        maxLength: 2048
        acceptsPaste: true
        placeholder: qsTr("GitHub pet link")
        foreground: root.palette.strong
        dim: root.palette.muted
        border: root.palette.rim
        accent: root.palette.focus
        fontFamily: root.palette.uiFamily
        fontSize: Typo.bodySmall
        radius: Style.space(6)
        Accessible.name: placeholder
        onEdited: function(value) { root.petLink = value }
        onClicked: forceActiveFocus()
        onFinished: root.parent.forceActiveFocus()
        onPasteRequested: root.service.pastePetLink()
        onSubmitted: if (installLink.enabled) root.service.installPetLink(root.petLink)
      }
      Ui.Button {
        id: installLink
        text: root.service && root.service.petInstallState === "loading" ? qsTr("Installing…") : qsTr("Install")
        foreground: root.palette.strong
        accent: root.palette.focus
        fontFamily: root.palette.uiFamily
        fontSize: Typo.bodySmall
        bordered: true
        enabled: root.petLink.trim() !== "" && root.service && root.service.petInstallState !== "loading"
        onClicked: if (enabled) root.service.installPetLink(root.petLink)
      }
      Connections {
        target: root.service && typeof root.service.pastePetLink === "function" ? root.service : null
        function onPetLinkPasted(link) {
          if (root.managingPets && petLinkField.activeFocus) root.petLink = link
        }
      }
    }
    ScrollView {
      id: petScroll
      visible: root.managingPets
      width: parent.width
      height: visible ? Math.min(Style.space(280), petList.implicitHeight) : 0
      clip: true
      ScrollBar.vertical.policy: ScrollBar.AsNeeded
      Column {
        id: petList
        width: petScroll.availableWidth
        spacing: Style.space(5)
        Repeater {
          id: petEntries
          model: root.managingPets ? root.petChoices : []
          delegate: Ui.Button {
            id: petOption
            required property var modelData
            required property int index
            readonly property bool selectedPet: root.petProvider ? root.providerChoice === modelData.id
              : root.selectedPets.indexOf(modelData.id) >= 0
            readonly property string installState: root.service ? root.service.petInstallState || "" : ""
            readonly property var atlas: root.installedPets.find(function(pet) { return pet.id === modelData.id })
            width: petList.width
            height: Math.max(implicitHeight, Style.space(38))
            text: modelData.installed ? (selectedPet ? "✓  " : "") + modelData.label
              : installState === "loading" ? qsTr("Downloading %1…").arg(modelData.label)
              : qsTr("Download %1").arg(modelData.label)
            foreground: root.palette.strong
            accent: root.palette.focus
            fontFamily: root.palette.uiFamily
            fontSize: Typo.body
            bordered: true
            enabled: modelData.installed || installState !== "loading"
            opacity: enabled ? 1 : 0.65
            onClicked: {
              root.petCursor = petOption.index
              root.changePet(petOption.modelData)
            }
            Image {
              anchors.left: parent.left
              anchors.leftMargin: Style.space(10)
              anchors.verticalCenter: parent.verticalCenter
              width: Style.space(28)
              height: Style.space(30)
              source: petOption.atlas ? petOption.atlas.url : ""
              sourceClipRect: Qt.rect(0, 0, 64, 70)
              fillMode: Image.PreserveAspectFit
              smooth: false
            }
            Clawd {
              visible: petOption.modelData.id === "clawd"
              anchors.left: parent.left
              anchors.leftMargin: Style.space(10)
              anchors.verticalCenter: parent.verticalCenter
              unit: Style.space(1.5)
              animate: false
              color: root.palette.crab
            }
            Rectangle {
              anchors.fill: parent
              radius: Style.space(6)
              visible: petOption.index === root.petCursor
              color: "transparent"
              border.color: root.palette.focus
            }
          }
        }
      }
    }
    Text {
      visible: root.managingPets && root.service !== null && ["ready", "error"].indexOf(root.service.petInstallState) >= 0
      width: parent.width
      text: root.service && root.service.petInstallState === "ready" ? qsTr("Pet installed.")
        : root.service && root.service.petInstallError || qsTr("Install failed. Try again.")
      wrapMode: Text.WordWrap
      textFormat: Text.PlainText
      color: root.palette.strong
      font.family: root.palette.uiFamily
      font.pixelSize: Typo.bodySmall
    }
    Text {
      visible: !root.managingPets && root.agents.length === 0
      width: parent.width
      text: root.service && root.service.known ? qsTr("No active agents") : qsTr("Waiting for active sessions")
      textFormat: Text.PlainText
      color: root.palette.muted
      font.family: root.palette.uiFamily
      font.pixelSize: Typo.body
    }
    ScrollView {
      id: scroll
      visible: !root.managingPets && root.agents.length > 0
      width: parent.width
      height: Math.min(Style.space(325), list.implicitHeight)
      clip: true
      ScrollBar.vertical.policy: ScrollBar.AsNeeded
      Column {
        id: list
        width: scroll.availableWidth
        spacing: Style.space(5)
        Repeater {
          id: entries
          model: root.agents
          delegate: Item {
            id: entry
            required property int index
            required property var modelData
            width: list.width
            height: Style.space(62)
            Rectangle {
              anchors.fill: parent
              radius: Style.space(14)
              color: entry.index === root.selection ? root.palette.selected : "transparent"
              border.width: 1
              border.color: entry.index === root.selection ? root.palette.focus : root.palette.rim
            }
            Item {
              x: Style.space(8)
              width: Style.space(36)
              height: Style.space(40)
              anchors.verticalCenter: parent.verticalCenter
              readonly property url atlas: Pets.atlasFor(entry.modelData.key, root.selectedPets, root.installedPets,
                entry.modelData.providerFamily, root.providerPets)
              readonly property string stateName: entry.modelData.state
              readonly property bool animate: root.active && !root.reduceMotion && !Style.reduceMotion

              Loader {
                id: pet
                anchors.fill: parent
                active: parent.atlas.toString() !== ""
                property url atlas: parent.atlas
                property bool animate: parent.animate
                property string stateName: parent.stateName
                sourceComponent: AnimatedSprite {
                  source: pet.atlas
                  frameWidth: 64
                  frameHeight: 70
                  frameCount: 6
                  frameY: pet.stateName === "plan" ? 140 : pet.stateName === "working" ? 70 : 0
                  frameDuration: 140
                  interpolate: false
                  smooth: false
                  paused: !pet.animate
                }
              }

              Clawd {
                anchors.centerIn: parent
                visible: !pet.active
                unit: Style.space(2)
                allowWide: false
                mood: parent.stateName === "input" || parent.stateName === "plan" ? "waiting"
                  : parent.stateName === "queued" || parent.stateName === "waiting" || parent.stateName === "background" ? "thinking" : "typing"
                animationPack: root.animationPack
                animate: visible && parent.animate
                color: root.palette.crab
              }
            }
            Column {
              anchors.left: parent.left
              anchors.leftMargin: Style.space(48)
              anchors.right: parent.right
              anchors.rightMargin: Style.space(12)
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)
              Text {
                width: parent.width
                text: entry.modelData.title
                textFormat: Text.PlainText
                color: root.palette.strong
                font.family: root.palette.uiFamily
                font.pixelSize: Typo.body
                font.bold: true
                elide: Text.ElideRight
              }
              Text {
                width: parent.width
                text: [entry.modelData.role === "session" ? qsTr("Session") : qsTr("Subagent"), entry.modelData.provider, entry.modelData.model, entry.modelData.tool, entry.modelData.stateLabel].filter(Boolean).join(" · ")
                textFormat: Text.PlainText
                color: root.palette.muted
                font.family: root.palette.uiFamily
                font.pixelSize: Typo.caption
                elide: Text.ElideRight
              }
            }
            HoverHandler { cursorShape: entry.modelData.openable ? Qt.PointingHandCursor : Qt.ArrowCursor }
            TapHandler {
              onTapped: {
                root.select(entry.index)
                if (entry.modelData.openable) root.threadRequested(entry.modelData.envId, entry.modelData.id)
              }
            }
            Accessible.role: entry.modelData.openable ? Accessible.Button : Accessible.ListItem
            Accessible.name: entry.modelData.title + ", " + entry.modelData.provider
          }
        }
      }
    }
  }
}
