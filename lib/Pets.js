.pragma library

var downloadable = [{ id: "merle-border-collie", label: "Merle Border Collie" }]

function validId(id) {
  return typeof id === "string" && id !== "clawd" && /^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(id) && id.length <= 48
}

function name(id) {
  if (id === "clawd") return "Clawd"
  return id.split("-").map(function(part) { return part.charAt(0).toUpperCase() + part.slice(1) }).join(" ")
}

function selected(setting, installed) {
  var ids = Array.isArray(setting) ? setting.slice(0, 25) : installed.map(function(pet) { return pet.id })
  return ids.filter(function(id, index) { return (id === "clawd" || validId(id)) && ids.indexOf(id) === index })
}

function choices(installed) {
  var result = [{ id: "clawd", label: "Clawd", installed: true }]
  for (var pet of installed) result.push({ id: pet.id, label: name(pet.id), installed: true })
  for (var pet of downloadable) {
    if (!installed.some(function(file) { return file.id === pet.id }))
      result.push({ id: pet.id, label: pet.label, installed: false })
  }
  return result
}

function providerChoice(provider, settings, installed) {
  if (provider !== "codex" && provider !== "claude") return "auto"
  var choice = settings && settings[provider]
  return choice === "clawd" || installed.some(function(pet) { return pet.id === choice }) ? choice : "auto"
}

function atlasFor(key, ids, installed, provider, settings) {
  var choice = providerChoice(provider, settings, installed)
  if (choice !== "auto") {
    var override = installed.find(function(pet) { return pet.id === choice })
    return override ? override.url : ""
  }
  var rotation = ids.filter(function(id) {
    return id === "clawd" || installed.some(function(file) { return file.id === id })
  })
  if (!rotation.length) return ""
  var hash = 0
  for (var i = 0; i < key.length; i++) hash = (Math.imul(hash, 31) + key.charCodeAt(i)) >>> 0
  var id = rotation[hash % rotation.length]
  var pet = installed.find(function(file) { return file.id === id })
  return pet ? pet.url : ""
}
