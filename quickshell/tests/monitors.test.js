// Uso: node --test quickshell/tests/
const test = require("node:test")
const assert = require("node:assert")
const { parse, current, layout, rescue } = require("../monitors.js")

const NORMAL = "(normal left inverted right x axis y axis)"
const INTERNAL_MODES = "   1920x1200     60.00*+  48.00\n   1920x1080     60.00\n"
const EXTERNAL_MODES = "   1920x1080     60.00*+\n   1280x720      60.00\n"
const xrandr = (internal, external, externalModes = EXTERNAL_MODES) =>
    `Screen 0: minimum 320 x 200, current 3840 x 1200, maximum 16384 x 16384\n` +
    `eDP-1 ${internal}\n${INTERNAL_MODES}` +
    `HDMI-1 ${external}\n${externalModes}` +
    `DP-1 disconnected ${NORMAL}\n`

const ON = `connected primary 1920x1200+0+0 ${NORMAL} 302mm x 188mm`
const OFF = `connected ${NORMAL} 302mm x 188mm`
const RIGHT = `connected 1920x1080+1920+0 ${NORMAL} 527mm x 296mm`
const GONE = `disconnected ${NORMAL}`
const UNPLUGGED = `disconnected 1920x1080+0+0 ${NORMAL} 0mm x 0mm`

test("lê conexão, posição e modos", () => {
    const [internal, external] = parse(xrandr(ON, RIGHT))
    assert.deepStrictEqual(internal, {
        name: "eDP-1", connected: true, active: true, position: "0,0",
        modes: ["1920x1200", "1920x1080"], preferred: "1920x1200",
    })
    assert.strictEqual(external.position, "1920,0")
})

test("reconhece o layout ligado", () => {
    assert.strictEqual(current(parse(xrandr(ON, RIGHT))), "extend")
    assert.strictEqual(current(parse(xrandr(ON, `connected 1920x1080+0+0 ${NORMAL}`))), "mirror")
    assert.strictEqual(current(parse(xrandr(OFF, RIGHT))), "external")
    assert.strictEqual(current(parse(xrandr(ON, GONE, ""))), "internal")
})

test("monta os argumentos de cada layout", () => {
    const outputs = parse(xrandr(ON, OFF, EXTERNAL_MODES))
    assert.strictEqual(layout(outputs, "extend").join(" "),
        "--output eDP-1 --mode 1920x1200 --pos 0x0 --output HDMI-1 --mode 1920x1080 --primary --right-of eDP-1")
    assert.strictEqual(layout(outputs, "mirror").join(" "),
        "--output eDP-1 --mode 1920x1080 --primary --pos 0x0 --output HDMI-1 --mode 1920x1080 --same-as eDP-1")
    assert.strictEqual(layout(outputs, "external").join(" "),
        "--output HDMI-1 --mode 1920x1080 --primary --pos 0x0 --output eDP-1 --off")
    assert.strictEqual(layout(outputs, "internal").join(" "),
        "--output eDP-1 --mode 1920x1200 --primary --pos 0x0")
})

test("depois de espelhar, estender volta à resolução nativa do notebook", () => {
    const mirrored = parse(xrandr(`connected primary 1920x1080+0+0 ${NORMAL}`, `connected 1920x1080+0+0 ${NORMAL}`)
        .replace("60.00*+  48.00", "60.00 +  48.00").replace("1920x1080     60.00\n", "1920x1080     60.00*\n"))
    assert.match(layout(mirrored, "extend").join(" "), /--output eDP-1 --mode 1920x1200 /)
})

test("sem monitor externo só existe o layout interno", () => {
    const outputs = parse(xrandr(ON, GONE, ""))
    for (const mode of ["extend", "mirror", "external"]) assert.strictEqual(layout(outputs, mode), null, mode)
})

test("cabo retirado em só externo religa a tela interna", () => {
    assert.strictEqual(rescue(parse(xrandr(OFF, UNPLUGGED, ""))).join(" "),
        "--output eDP-1 --mode 1920x1200 --primary --pos 0x0 --output HDMI-1 --off")
    assert.strictEqual(rescue(parse(xrandr(OFF, GONE, ""))).join(" "), "--output eDP-1 --mode 1920x1200 --primary --pos 0x0")
    assert.strictEqual(rescue(parse(xrandr(OFF, RIGHT))), null)
    assert.strictEqual(rescue(parse(xrandr(ON, UNPLUGGED, ""))), null)
    assert.strictEqual(rescue([]), null)
})
