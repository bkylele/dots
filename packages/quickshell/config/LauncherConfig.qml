import QtQuick

// The launcher (panel id "launcher").
QtObject {
    // Result providers, in priority order. id "foo" loads
    // modules/launcher/providers/Foo.qml.
    property list<string> providers: ["apps", "calculator", "commands", "shell"]

    property int width: 560
    property int maxResults: 8
    // Enable explicit interactive shell mode. Type `>` followed by a command.
    property bool allowShellCommands: true
    // Explicit commands available in the launcher. Each command is an argv
    // array, passed directly to the process without a shell. Example:
    // [{ id: "notify", name: "Notify", description: "Send a test message",
    //    argv: ["notify-send", "Hello", "from the launcher"] }]
    // Edit this list in Config.qml to add trusted commands.
    property list<var> commands: []

    // Result selections kept in the run history.
    property int historySize: 100
}
