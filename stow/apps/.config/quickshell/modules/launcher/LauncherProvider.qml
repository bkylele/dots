import QtQuick
import Quickshell

// Root type of a launcher provider (modules/launcher/providers/*.qml). Provider
// "foo-bar" lives at providers/FooBar.qml and is listed in
// Config.launcher.providers; LauncherPanel loads it with EntryLoader and asks
// every loaded provider, in config order, for results. Declare `providerId`,
// override search() and activate(), and emit resultsChanged when results
// depend on something that changes on its own (see Apps.qml).
//
// A result is a plain object:
//   providerId       this provider's providerId
//   key              unique within the provider; with providerId it identifies
//                    the result in the history
//   title, subtitle  what the row shows
//   value            what activate() acts on (an app id, a command line...)
//   historyEligible  optional; false keeps the result out of the history
// search() must be side-effect free; activate() performs the action.
Scope {
    property string providerId: ""
    // True: this provider only answers queries that start with ">", and its
    // history entries only show in that mode (shell commands).
    property bool commandMode: false

    signal resultsChanged

    // Up to `limit` results for `query`. Command providers get the query with
    // its leading ">".
    function search(query: string, limit: int): var {
        return [];
    }

    // Performs the action for one of this provider's results. Return true when
    // it ran: the result is then recorded in the history and the panel closes.
    function activate(result: var): bool {
        return false;
    }
}
