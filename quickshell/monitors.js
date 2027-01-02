// Layouts de monitor a partir do "xrandr --query".
// Carregado pelo QML e pelo node (tests/monitors.test.js): sem dependências de nenhum dos dois.

function parse(text) {
    var outputs = []
    text.split("\n").forEach(function (line) {
        var head = line.match(/^(\S+) (connected|disconnected)( primary)?( \d+x\d+\+(\d+)\+(\d+))?/)
        if (head) {
            outputs.push({
                name: head[1],
                connected: head[2] === "connected",
                active: !!head[4],
                position: head[4] ? head[5] + "," + head[6] : "",
                modes: [],
                preferred: ""
            })
            return
        }
        var mode = line.match(/^ {3}(\d+x\d+)\S*\s+(.*)$/)
        if (!mode || !outputs.length) return
        var output = outputs[outputs.length - 1]
        output.modes.push(mode[1])
        if (mode[2].indexOf("+") >= 0 && !output.preferred) output.preferred = mode[1]
    })
    return outputs
}

function internalOf(outputs) {
    return outputs.find(function (output) { return output.name.indexOf("eDP") === 0 && output.connected })
}

function externalOf(outputs) {
    return outputs.find(function (output) { return output.name.indexOf("eDP") !== 0 && output.connected })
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
    if (mode === "internal") {
        if (!internal) return null
        return ["--output", internal.name].concat(native(internal), ["--primary", "--pos", "0x0"],
            off(outputs, [internal.name]))
    }
    if (!external) return null
    if (mode === "external") {
        return ["--output", external.name].concat(native(external), ["--primary", "--pos", "0x0"],
            off(outputs, [external.name]))
    }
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

// com "só externo" e o cabo retirado não sobra tela: religa a interna
function rescue(outputs) {
    var alive = outputs.some(function (output) { return output.connected && output.active })
    return alive ? null : layout(outputs, "internal")
}

if (typeof module !== "undefined") module.exports = { parse, current, layout, rescue }
