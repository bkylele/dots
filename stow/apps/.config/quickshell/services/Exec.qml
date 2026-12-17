pragma Singleton

import QtQuick
import Quickshell

// Running programs.
//
// Test runs set QS_DRY_RUN=1 (tools/qstest.sh always does): then commands with
// system-wide effects (suspend, reboot, poweroff, logout, real screen locking)
// are logged instead of run. Every such action must go through `system()` or
// check `dryRun` itself.
Singleton {
    id: root

    readonly property bool dryRun: Quickshell.env("QS_DRY_RUN") === "1"
    // Running inside the nested test compositor (tools/nested.sh), where
    // locking or DPMS only affect the nested session.
    readonly property bool nested: Quickshell.env("QS_TEST_NESTED") === "1"

    // Starts a program fully detached from the shell: own session, stdio closed.
    // (Inheriting Quickshell's pipes makes Electron apps die with EPIPE.)
    function detached(argv: var, workingDirectory: string): void {
        if (!argv || argv.length === 0)
            return;
        const command = ["setsid", "-f", "sh", "-c", 'exec "$@" </dev/null >/dev/null 2>&1', "sh"].concat(Array.from(argv));
        if (workingDirectory)
            Quickshell.execDetached({ command, workingDirectory });
        else
            Quickshell.execDetached(command);
    }

    // Like detached(), for commands that affect the whole system. Returns false
    // (and only logs) in a dry run.
    function system(argv: var): bool {
        if (!allowed(`run ${JSON.stringify(Array.from(argv))}`))
            return false;
        detached(argv, "");
        return true;
    }

    // Guards a system change made without a command (a D-Bus property, a
    // device method): true when it may happen; in a dry run, logs and false.
    //   if (!Exec.allowed("toggle Wi-Fi")) return;
    function allowed(what: string): bool {
        if (dryRun)
            console.log(`Exec: DRY RUN, not going to ${what}`);
        return !dryRun;
    }
}
