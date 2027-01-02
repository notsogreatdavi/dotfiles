// Layouts de monitor a partir do "xrandr --query".
// Carregado pelo QML e pelo node (tests/monitors.test.js): sem dependências de nenhum dos dois.

function parse(text) {
    var outputs = []
    text.split("\n").forEach(function (line) {
        var head = line.match(
            /^(\S+) (connected|disconnected)( primary)?( \d+x\d+\+(\d+)\+(\d+))?( left| right| inverted)?/)
        if (head) {
            outputs.push({
                name: head[1],
                connected: head[2] === "connected",
                primary: !!head[3],
                active: !!head[4],
                position: head[4] ? head[5] + "," + head[6] : "",
                rotation: head[7] ? head[7].trim() : "normal",
                modes: [],
                preferred: "",
                current: "",
                rate: ""
            })
            return
        }
        var mode = line.match(/^ {3}(\d+x\d+)\S*\s+(.*)$/)
        if (!mode || !outputs.length) return
        var output = outputs[outputs.length - 1]
        output.modes.push(mode[1])
        if (mode[2].indexOf("+") >= 0 && !output.preferred) output.preferred = mode[1]
        var rate = mode[2].match(/([\d.]+)\*/)
        if (rate) {
            output.current = mode[1]
            output.rate = rate[1]
        }
    })
    return outputs
}

function isInternal(output) {
    return output.name.indexOf("eDP") === 0
}

function internalOf(outputs) {
    return outputs.find(function (output) { return isInternal(output) && output.connected })
}

function externalOf(outputs) {
    return outputs.find(function (output) { return !isInternal(output) && output.connected })
}

function externalName(outputs) {
    var external = externalOf(outputs)
    return external ? external.name : ""
}

// "extend", "mirror", "external", "internal" ou "" quando nada reconhecível está ligado
function current(outputs) {
    var internal = internalOf(outputs)
    var external = externalOf(outputs)
    var inside = internal && internal.active
    var outside = external && external.active
    if (inside && outside) return internal.position === external.position ? "mirror" : "extend"
    return outside ? "external" : inside ? "internal" : ""
}

// desliga o que ficou ligado fora do layout escolhido, inclusive cabo já retirado
function off(outputs, keep) {
    return outputs
        .filter(function (output) { return output.active && keep.indexOf(output.name) < 0 })
        .reduce(function (args, output) { return args.concat("--output", output.name, "--off") }, [])
}

// "--auto" mantém o modo de uma tela já ligada: depois de espelhar, ela ficaria na resolução menor
function native(output) {
    return output.preferred ? ["--mode", output.preferred] : ["--auto"]
}

// argumentos do xrandr para um layout, ou null se faltar monitor
function layout(outputs, mode) {
    var internal = internalOf(outputs)
    var external = externalOf(outputs)
    function only(output) {
        return ["--output", output.name].concat(native(output), ["--primary", "--pos", "0x0"],
            off(outputs, [output.name]))
    }
    if (mode === "internal") return internal ? only(internal) : null
    if (!external) return null
    if (mode === "external") return only(external)
    if (!internal) return null
    var keep = off(outputs, [internal.name, external.name])
    if (mode === "extend") {
        // o monitor externo fica à esquerda do notebook na mesa
        return ["--output", internal.name].concat(native(internal), ["--pos", "0x0", "--output", external.name],
            native(external), ["--primary", "--left-of", internal.name], keep)
    }
    // espelhar na maior resolução do externo que a tela interna também tem
    var common = [external.preferred].concat(external.modes).find(function (size) {
        return size && internal.modes.indexOf(size) >= 0
    })
    return ["--output", internal.name].concat(common ? ["--mode", common] : native(internal),
        ["--primary", "--pos", "0x0", "--output", external.name], common ? ["--mode", common] : native(external),
        ["--same-as", internal.name], keep)
}

// desliga a saída que ficou ativa sem cabo; sem outro monitor ligado, volta à tela do notebook
function rescue(outputs) {
    var alive = outputs.filter(function (output) { return output.connected && output.active })
    var stale = outputs.some(function (output) { return !output.connected && output.active })
    if (alive.length && !stale) return null
    var internal = internalOf(outputs)
    if (!alive.some(function (output) { return output !== internal })) return layout(outputs, "internal")
    return off(outputs, alive.map(function (output) { return output.name }))
}

// monitor externo que acabou de chegar, já com modos; "" na primeira leitura
function arrived(before, after) {
    if (!before.length) return ""
    function ready(output) { return !isInternal(output) && output.connected && output.modes.length > 0 }
    var had = before.filter(ready).map(function (output) { return output.name })
    var found = after.find(function (output) { return ready(output) && had.indexOf(output.name) < 0 })
    return found ? found.name : ""
}

// argumentos que devolvem o que está na tela agora
function snapshot(outputs) {
    return outputs.reduce(function (args, output) {
        if (!output.connected) return args
        if (!output.active) return args.concat("--output", output.name, "--off")
        return args.concat("--output", output.name,
            output.current ? ["--mode", output.current, "--rate", output.rate] : native(output),
            ["--pos", output.position.replace(",", "x"), "--rotate", output.rotation],
            output.primary ? ["--primary"] : [])
    }, [])
}

// "1920×1080 · estendido à esquerda do notebook"
function summary(outputs) {
    var internal = internalOf(outputs)
    var external = externalOf(outputs)
    if (!external) return ""
    var size = (external.current || external.preferred).replace("x", "×")
    var mode = current(outputs)
    var where = "desligado"
    if (mode === "mirror") where = "espelhado no notebook"
    if (mode === "external") where = "só o monitor externo"
    if (mode === "extend") {
        var offset = parseInt(external.position, 10) - parseInt(internal.position, 10)
        where = "estendido" + (offset < 0 ? " à esquerda do notebook" : offset > 0 ? " à direita do notebook" : "")
    }
    return size + " · " + where
}

if (typeof module !== "undefined")
    module.exports = { parse, current, externalName, layout, rescue, arrived, snapshot, summary }
