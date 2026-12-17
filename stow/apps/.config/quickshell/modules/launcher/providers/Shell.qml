import QtQuick
import qs.config
import qs.services
import qs.modules.launcher

// Deliberate local command mode only: the user must type `>` before the shell
// text. App metadata and configured command results never flow into this path.
LauncherProvider {
    providerId: "shell"
    commandMode: true

    function search(query: string, limit: int): var {
        if (!Config.launcher.allowShellCommands || !query.startsWith(">"))
            return [];

        const command = query.slice(1).trim();
        if (!command)
            return [];

        // Keep ordinary recall while avoiding leading-space commands (the
        // conventional shell-history opt-out) and common inline credentials.
        const leadingSpace = /^\s{2}/.test(query.slice(1));
        const looksSensitive = /\b(?:pass(?:word)?|token|secret|api[_-]?key)\s*[:=]/i.test(command);
        return [{
            providerId,
            key: command,
            title: command,
            subtitle: "Run command",
            value: command,
            historyEligible: !(leadingSpace || looksSensitive)
        }];
    }

    function activate(result: var): bool {
        if (!Config.launcher.allowShellCommands || !result.value)
            return false;
        // Exec.system honors QS_DRY_RUN used by staging verification.
        Exec.system(["sh", "-c", result.value]);
        return true;
    }
}
