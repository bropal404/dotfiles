pragma Singleton
import Quickshell
import QtQuick

// Small arithmetic evaluator (recursive descent; no JavaScript eval).
Singleton {
    readonly property var fns: ({ sqrt: Math.sqrt, abs: Math.abs, sin: Math.sin, cos: Math.cos, tan: Math.tan,
        log: Math.log10, ln: Math.log, round: Math.round, floor: Math.floor, ceil: Math.ceil, exp: Math.exp })
    readonly property var consts: ({ pi: Math.PI, e: Math.E, tau: 2 * Math.PI })
    readonly property var has: Object.prototype.hasOwnProperty

    // returns a number, or null if `src` is not a complete expression
    function evaluate(src) {
        const s = src.replace(/\s+/g, "").replace(/×/g, "*").replace(/÷/g, "/").toLowerCase();
        const tk = s.match(/\d+(\.\d*)?(e[+-]?\d+)?|\.\d+|[a-z]+|\*\*|[-+*\/%^()]/g);
        if (!tk || tk.join("") !== s) return null;
        let i = 0;
        const fail = () => { throw new Error("syntax"); };
        const peek = () => tk[i];
        const take = () => tk[i++];
        function sum() { let v = product(); while (peek() === "+" || peek() === "-") v = take() === "+" ? v + product() : v - product(); return v; }
        function product() {
            let v = unary();
            while (peek() === "*" || peek() === "/" || peek() === "%") { const op = take(), r = unary(); v = op === "*" ? v * r : op === "/" ? v / r : v % r; }
            return v;
        }
        function unary() { return peek() === "-" ? (take(), -unary()) : peek() === "+" ? (take(), unary()) : power(); }
        function power() { const v = atom(); return peek() === "^" || peek() === "**" ? (take(), Math.pow(v, unary())) : v; };
        function atom() {
            const t = take();
            if (t === undefined) fail();
            if (t === "(") { const v = sum(); if (take() !== ")") fail(); return v; }
            if (/^[\d.]/.test(t)) return Number(t);
            if (has.call(consts, t)) return consts[t];
            if (has.call(fns, t) && peek() === "(") return fns[t](atom());
            return fail();
        }
        try { const v = sum(); return i === tk.length && isFinite(v) ? v : null; } catch (e) { return null; }
    }
    function format(v) { return String(parseFloat(v.toPrecision(12))); }
}
