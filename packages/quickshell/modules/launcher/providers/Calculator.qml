import QtQuick
import Quickshell
import qs.modules.launcher

// Small recursive-descent arithmetic parser. Expressions are parsed as data;
// no JavaScript eval or process shell is involved.
LauncherProvider {
    providerId: "calculator"

    function evaluate(source: string): string {
        const input = source.replace(/\s+/g, "");
        if (!input || !/^[0-9.+*/%()\-]+$/.test(input))
            return "";

        let at = 0;
        function expression() {
            let value = term();
            while (input[at] === "+" || input[at] === "-") {
                const op = input[at++];
                const rhs = term();
                value = op === "+" ? value + rhs : value - rhs;
            }
            return value;
        }
        function term() {
            let value = factor();
            while (input[at] === "*" || input[at] === "/" || input[at] === "%") {
                const op = input[at++];
                const rhs = factor();
                if ((op === "/" || op === "%") && rhs === 0)
                    throw new Error("division by zero");
                value = op === "*" ? value * rhs : op === "/" ? value / rhs : value % rhs;
            }
            return value;
        }
        function factor() {
            if (input[at] === "+") { at++; return factor(); }
            if (input[at] === "-") { at++; return -factor(); }
            if (input[at] === "(") {
                at++;
                const value = expression();
                if (input[at++] !== ")")
                    throw new Error("missing close parenthesis");
                return value;
            }
            const match = input.slice(at).match(/^(?:\d+\.?\d*|\.\d+)/);
            if (!match)
                throw new Error("expected a number");
            at += match[0].length;
            return Number(match[0]);
        }

        try {
            const result = expression();
            if (at !== input.length || !Number.isFinite(result))
                return "";
            return Number(result.toPrecision(12)).toString();
        } catch (e) {
            return "";
        }
    }

    function search(query: string, limit: int): var {
        const result = evaluate(query);
        if (!result || query.trim().length < 2)
            return [];
        return [{ providerId, key: query.trim(), title: result, subtitle: `Copy result for ${query.trim()}`, value: result }];
    }

    function activate(result: var): bool {
        Quickshell.clipboardText = result.value;
        return true;
    }
}
