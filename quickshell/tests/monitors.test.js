// Uso: node --test quickshell/tests/
const test = require("node:test")
const assert = require("node:assert")
const { parse, current, externalName, layout, rescue, arrived, snapshot, summary } = require("../monitors.js")

const NORMAL = "(normal left inverted right x axis y axis)"
const INTERNAL_MODES = "   1920x1200     60.00*+  48.00\n   1920x1080     60.00\n"
const EXTERNAL_MODES = "   1920x1080     60.00*+\n   1280x720      60.00\n"
const xrandr = (internal, external, externalModes = EXTERNAL_MODES, internalModes = INTERNAL_MODES) =>
    `Screen 0: minimum 320 x 200, current 3840 x 1200, maximum 16384 x 16384\n` +
    `eDP-1 ${internal}\n${internalModes}` +
    `HDMI-1 ${external}\n${externalModes}` +
    `DP-1 disconnected ${NORMAL}\n`

const ON = `connected primary 1920x1200+0+0 ${NORMAL} 302mm x 188mm`
const OFF = `connected ${NORMAL} 302mm x 188mm`
const INNER = `connected 1920x1200+0+0 ${NORMAL} 302mm x 188mm`
const SHIFTED = `connected 1920x1200+1920+0 ${NORMAL} 302mm x 188mm`
const ORIGIN = `connected primary 1920x1080+0+0 ${NORMAL} 527mm x 296mm`
const RIGHT = `connected primary 1920x1080+1920+0 ${NORMAL} 527mm x 296mm`
const GONE = `disconnected ${NORMAL}`
const UNPLUGGED = `disconnected 1920x1080+1920+0 ${NORMAL} 0mm x 0mm`
const both = () => parse(xrandr(SHIFTED, ORIGIN))
const alone = () => parse(xrandr(ON, GONE, ""))

test("lê conexão, posição, modos e o que está em uso", () => {
    const [internal, external] = both()
    assert.deepStrictEqual(internal, {
        name: "eDP-1", connected: true, primary: false, active: true, position: "1920,0", rotation: "normal",
        modes: ["1920x1200", "1920x1080"], preferred: "1920x1200", current: "1920x1200", rate: "60.00",
    })
    assert.strictEqual(external.primary, true)
    assert.strictEqual(external.position, "0,0")
    const rotated = parse(xrandr(ON, `connected 1080x1920+1920+0 left ${NORMAL}`))[1]
    assert.strictEqual(rotated.rotation, "left")
    assert.strictEqual(parse(xrandr(ON, OFF))[1].rotation, "normal")
})

test("reconhece o layout ligado", () => {
    assert.strictEqual(current(both()), "extend")
    assert.strictEqual(current(parse(xrandr(ON, ORIGIN))), "mirror")
    assert.strictEqual(current(parse(xrandr(OFF, RIGHT))), "external")
    assert.strictEqual(current(alone()), "internal")
    assert.strictEqual(externalName(both()), "HDMI-1")
    assert.strictEqual(externalName(alone()), "")
})

test("monta os argumentos de cada layout, com o externo à esquerda", () => {
    const outputs = parse(xrandr(ON, OFF))
    assert.strictEqual(layout(outputs, "extend").join(" "),
        "--output eDP-1 --mode 1920x1200 --pos 0x0 --output HDMI-1 --mode 1920x1080 --primary --left-of eDP-1")
    assert.strictEqual(layout(outputs, "mirror").join(" "),
        "--output eDP-1 --mode 1920x1080 --primary --pos 0x0 --output HDMI-1 --mode 1920x1080 --same-as eDP-1")
    assert.strictEqual(layout(outputs, "external").join(" "),
        "--output HDMI-1 --mode 1920x1080 --primary --pos 0x0 --output eDP-1 --off")
    assert.strictEqual(layout(outputs, "internal").join(" "),
        "--output eDP-1 --mode 1920x1200 --primary --pos 0x0")
})

test("depois de espelhar, estender volta à resolução nativa do notebook", () => {
    const mirrored = parse(xrandr(`connected primary 1920x1080+0+0 ${NORMAL}`, ORIGIN, EXTERNAL_MODES,
        "   1920x1200     60.00 +\n   1920x1080     60.00*\n"))
    assert.strictEqual(mirrored[0].current, "1920x1080")
    assert.match(layout(mirrored, "extend").join(" "), /--output eDP-1 --mode 1920x1200 /)
})

test("sem monitor externo só existe o layout interno", () => {
    for (const mode of ["extend", "mirror", "external"]) assert.strictEqual(layout(alone(), mode), null, mode)
})

test("cabo retirado desliga a saída e devolve a tela do notebook", () => {
    const back = "--output eDP-1 --mode 1920x1200 --primary --pos 0x0 --output HDMI-1 --off"
    // só externo, estendido e espelhado
    assert.strictEqual(rescue(parse(xrandr(OFF, UNPLUGGED, ""))).join(" "), back)
    assert.strictEqual(rescue(parse(xrandr(INNER, UNPLUGGED, ""))).join(" "), back)
    assert.strictEqual(rescue(parse(xrandr(ON, UNPLUGGED, ""))).join(" "), back)
    assert.strictEqual(rescue(parse(xrandr(OFF, GONE, ""))).join(" "),
        "--output eDP-1 --mode 1920x1200 --primary --pos 0x0")
    assert.strictEqual(rescue(parse(xrandr(OFF, RIGHT))), null)
    assert.strictEqual(rescue(both()), null)
    assert.strictEqual(rescue(alone()), null)
    assert.strictEqual(rescue([]), null)
})

test("com outro monitor ainda ligado, só a saída sem cabo é desligada", () => {
    const outputs = parse(xrandr(INNER, RIGHT).replace(`DP-1 disconnected ${NORMAL}`,
        `DP-1 disconnected 1920x1080+3840+0 ${NORMAL}`))
    assert.strictEqual(rescue(outputs).join(" "), "--output DP-1 --off")
})

test("percebe o monitor que chegou", () => {
    const plugged = parse(xrandr(ON, OFF))
    assert.strictEqual(arrived(alone(), plugged), "HDMI-1")
    assert.strictEqual(arrived(plugged, both()), "")
    assert.strictEqual(arrived([], plugged), "")
    // conectado antes de o X listar os modos: conta quando eles aparecem
    const blank = parse(xrandr(ON, OFF, ""))
    assert.strictEqual(arrived(alone(), blank), "")
    assert.strictEqual(arrived(blank, plugged), "HDMI-1")
})

test("o retrato devolve exatamente o que estava na tela", () => {
    assert.strictEqual(snapshot(both()).join(" "),
        "--output eDP-1 --mode 1920x1200 --rate 60.00 --pos 1920x0 --rotate normal " +
        "--output HDMI-1 --mode 1920x1080 --rate 60.00 --pos 0x0 --rotate normal --primary")
    assert.strictEqual(snapshot(parse(xrandr(ON, OFF))).join(" "),
        "--output eDP-1 --mode 1920x1200 --rate 60.00 --pos 0x0 --rotate normal --primary --output HDMI-1 --off")
})

test("descreve o monitor externo", () => {
    assert.strictEqual(summary(both()), "1920×1080 · estendido à esquerda do notebook")
    assert.strictEqual(summary(parse(xrandr(INNER, RIGHT))), "1920×1080 · estendido à direita do notebook")
    assert.strictEqual(summary(parse(xrandr(ON, ORIGIN))), "1920×1080 · espelhado no notebook")
    assert.strictEqual(summary(parse(xrandr(OFF, RIGHT))), "1920×1080 · só o monitor externo")
    assert.strictEqual(summary(parse(xrandr(ON, OFF))), "1920×1080 · desligado")
    assert.strictEqual(summary(alone()), "")
})
