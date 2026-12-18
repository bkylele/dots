import QtQuick
import qs.config
import qs.services
import qs.modules.launcher

// Configured commands are trusted user-authored argv arrays. They are passed
// directly to the process as argv.
LauncherProvider {
    providerId: "commands"

    function search(query: string, limit: int): var {
        const needle = query.trim().toLowerCase();
        if (!needle)
            return [];
        const found = [];
        for (const command of Config.launcher.commands) {
            if (!command || !Array.isArray(command.argv) || command.argv.length === 0)
                continue;
            const name = String(command.name ?? command.id ?? command.argv[0]);
            const description = String(command.description ?? "");
            if (`${name} ${description}`.toLowerCase().includes(needle))
                found.push({ providerId, key: String(command.id ?? name), title: name, subtitle: description || command.argv.join(" "), value: String(command.id ?? name) });
            if (found.length >= limit)
                break;
        }
        return found;
    }

    function activate(result: var): bool {
        const command = Config.launcher.commands.find(item => item && String(item.id ?? item.name ?? item.argv?.[0]) === result.key);
        if (!command || !Array.isArray(command.argv) || command.argv.length === 0)
            return false;
        Exec.system(command.argv);
        return true;
    }
}
