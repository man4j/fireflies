import './style.css'
import { Cycle, free } from './cycle'
import { MusicLoop } from './music-loop'
import { createBloom } from './bloom'
import { createVenom } from './swarm-venom'
import { createWyvern } from './swarm-wyvern'
import { createBlake } from './swarm-blake'
import { particleLayers } from './particle-layers'
import * as THREE from 'three'
import motionShader from './swarm-motion.glsl?raw'
import swimShader from './swim.glsl?raw'
import swarmShader from './swarm.vert?raw'
import engineModel from './engine.glsl?raw'
import engineShader from './swarm-engine.vert?raw'
import mechanismShader from './mechanism.vert?raw'
import watchShader from './watch.glsl?raw'
import jetAxis from './jet-axis.glsl?raw'
import standShader from './jet-stand.vert?raw'
import jetShader from './jet.glsl?raw'
import dnaShader from './dna.glsl?raw'
import fireShader from './fire.glsl?raw'
import { watchTrain } from './watch-train'
import { phaseOffsets } from './engine-cycle'
import dolphinsShader from './dolphins.glsl?raw'
import schoolShader from './school.glsl?raw'
import mantaShader from './manta.glsl?raw'
import jellyfishShader from './jellyfish.glsl?raw'
import fragmentShader from './swarm.frag?raw'
import motesShader from './motes.vert?raw'

const get = (id: string) => document.getElementById(id)!
const panel = get('panel') as HTMLFormElement
const intro = get('intro')
const header = document.querySelector('header')!
const modes = Array.from(document.querySelectorAll<HTMLButtonElement>('#modes button'))
const defaultMode = modes.findIndex(button => button.getAttribute('aria-pressed') === 'true')
const canvas = document.querySelector('canvas')!
const context = canvas.getContext('webgl2', { alpha: true, depth: true })
if (!context) {
  get('error').hidden = false
  intro.hidden = true
  throw new Error('WebGL 2 unavailable')
}
const renderer = new THREE.WebGLRenderer({ canvas, context, alpha: true })
const scene = new THREE.Scene()
const camera = new THREE.PerspectiveCamera(42, 1, .1, 50)
camera.position.z = 7
const pivot = new THREE.Group()
pivot.add(camera)
scene.add(pivot)

const uniforms = {
  dolphins: { value: false }, school: { value: false }, wideScale: { value: 1 },
  manta: { value: false }, jellyfish: { value: false },
  assembly: { value: 0 }, pathMode: { value: defaultMode },
  time: { value: 0 }, twist: { value: 0 }, glow: { value: 0 },
  brightness: { value: 1 }, scale: { value: 1 }, exposure: { value: 1 }
}
const material = new THREE.ShaderMaterial({
  vertexShader: motionShader + swimShader + swarmShader
    .replace('#include <jellyfish>', jellyfishShader)
    .replace('#include <dolphins>', dolphinsShader)
    .replace('#include <school>', schoolShader)
    .replace('#include <manta>', mantaShader),
  uniforms, fragmentShader, transparent: true,
  blending: THREE.AdditiveBlending, depthWrite: false, depthTest: false
})
const engineUniforms = {
  ...uniforms, density: { value: .6 },
  cycleStroke: { value: 2 }, phaseOffsets: { value: phaseOffsets },
  engineYaw: { value: 0 }, engineScale: { value: 1 },
  enginePointSize: { value: 1 }, engineBrightness: { value: 1 }
}
const engineMaterial = new THREE.ShaderMaterial({
  uniforms: engineUniforms,
  vertexShader: motionShader + engineModel + engineShader,
  fragmentShader, transparent: true, blending: THREE.AdditiveBlending,
  depthWrite: false, depthTest: false
})
// Hold the clock on pause. On resume, sample local time without applying demo speed.
const watchTime = new THREE.Vector3()
let watchMinute = 0
function syncWatch() {
  const now = new Date()
  const seconds = now.getSeconds() + now.getMilliseconds()/1000
  const minutes = now.getMinutes() + seconds/60
  // Keep the train moving across minute boundaries, including midnight.
  watchTime.set(now.getHours()%12 + minutes/60, minutes, (now.getTime()-watchMinute)/1000)
}

function mechanism(shader: string, span: number, extent: number) {
  const values = {
    ...uniforms, running: { value: 0 }, bank: { value: 0 },
    wheels: { value: watchTrain }, watchTime: { value: watchTime },
    mechScale: { value: 1 }, mechSize: { value: 1 }, mechLight: { value: 1 }
  }
  const material = new THREE.ShaderMaterial({
    uniforms: values,
    vertexShader: motionShader + mechanismShader.replace('#include <mechanism>', shader),
    fragmentShader, transparent: true, blending: THREE.AdditiveBlending,
    depthWrite: false, depthTest: false
  })
  return { material, span, extent, values }
}
const jet = mechanism(jetAxis + jetShader, 14.7, 5.85)
const mechanisms = new Map([
  ['watch', mechanism(watchShader, 7.3, 6.85)],
  ['jet', jet],
  ['dna', mechanism(dnaShader, 13.65, 5.85)],
  ['fire', mechanism(fireShader, 7.85, 9.85)]
])
const swarm = new THREE.Points(new THREE.BufferGeometry(), material)
swarm.frustumCulled = false
scene.add(swarm)

const stand = particleLayers(new THREE.BufferGeometry(),
  standShader.replace('#include <jetAxis>', jetAxis), jet.values, false).swarm
stand.geometry.setDrawRange(0, 9600)
swarm.add(stand)

// Reuse a small prefix of the swarm seeds for the surrounding water or embers.
const moteMode = { value: 0 }
const motes = new THREE.Points(new THREE.BufferGeometry(), new THREE.ShaderMaterial({
  uniforms: { ...uniforms, moteMode }, vertexShader: swimShader + motesShader, fragmentShader,
  transparent: true, blending: THREE.AdditiveBlending, depthWrite: false
}))
motes.frustumCulled = false
scene.add(motes)

let speed = 1
let dirty = true
const shape = get('shape') as HTMLSelectElement
const firstScene = new URLSearchParams(location.search).get('scene')
if (firstScene && Array.from(shape.options).some(option => option.value === firstScene)) shape.value = firstScene
let cycle = new Cycle()
let automatic = true
const auto = get('auto')
const assembly = get('assembly') as HTMLInputElement
const percent = document.querySelector<HTMLOutputElement>('#morph output')!

const engineDuration = 25
const proceduralDurations = new Map([
  ['jellyfish', 20], ['manta', 20], ['school', 25], ['dolphins', 25], ['engine', engineDuration],
  ['watch', 20], ['jet', 20], ['dna', 20], ['fire', 25]
])

type ModelFactory = typeof createVenom | typeof createWyvern | typeof createBlake
type Model = Awaited<ReturnType<ModelFactory>>
type ModelEntry = {
  create: ModelFactory
  duration: number
  model?: Model
  loading?: Promise<void>
}
const models = new Map<string, ModelEntry>([
  ['venom', { create: createVenom, duration: 20 }],
  ['mega', { create: createWyvern, duration: 20 }],
  ['blake', { create: createBlake, duration: 25 }]
])
let activeModel: Model | undefined

function prepareModel(name: string) {
  const entry = models.get(name)!
  entry.loading ??= entry.create(uniforms).then(model => {
    model.setParticles(swarm.geometry)
    entry.model = model
    scene.add(model.swarm)
    fitModels()
  }).catch(error => {
    console.error(error)
    const option = shape.querySelector<HTMLOptionElement>('option[value="' + name + '"]')!
    option.disabled = true
    option.text += ' недоступен'
    if (shape.value === name) {
      shape.selectedIndex = 0
      selectShape()
    }
  })
  return entry.loading
}

function setAssembly(amount: number) {
  const ready = proceduralDurations.has(shape.value) || activeModel
  uniforms.assembly.value = ready ? amount : 0
  const n = Math.round(amount * 100)
  if (percent.value !== n + '%' || !assembly.style.length) {
    assembly.valueAsNumber = n
    assembly.style.setProperty('--fill', n + '%')
    percent.value = n + '%'
  }
  dirty = true
}

let engineTime = 0
function animateEngine(seconds: number) {
  engineTime += seconds
  engineUniforms.cycleStroke.value = (2 + engineTime / 2) % 4
  // The engine starts turning after free flight. Face broadside at mid-hold.
  const midpoint = (engineDuration - free) / 2
  engineUniforms.engineYaw.value = Math.PI / 2 + (engineTime - midpoint) * .034
}

let dolphinTurn = 0
function animateDolphinCamera(seconds: number) {
  const amount = cycle.amount
  if (amount === 0) dolphinTurn = 0
  if (amount === 1) dolphinTurn = Math.min(1, dolphinTurn + seconds / 16)
  // The pair swims toward +X. Ease ten degrees toward their noses, then
  // blend back to the shared camera as the dolphins disperse.
  const turn = .5 - .5 * Math.cos(Math.PI * dolphinTurn)
  pivot.rotation.y = Math.PI / 18 * turn * amount * amount * (3 - 2 * amount)
}

async function selectShape() {
  const name = shape.value
  swarm.rotation.set(0,0,0)
  pivot.rotation.set(0,0,0)
  dolphinTurn = 0
  swarm.visible = true
  if (activeModel) activeModel.swarm.visible = false
  activeModel = undefined
  const machine = mechanisms.get(name)
  if (machine) machine.values.running.value = 5 * cycle.amount
  if (name === 'watch') {
    watchMinute = Math.floor(Date.now()/60000)*60000
    syncWatch()
  }
  swarm.material = machine?.material ?? (name === 'engine' ? engineMaterial : material)
  if (name === 'engine') {
    prepareModel('venom')
    engineTime = 5 * cycle.amount
    animateEngine(0)
  }
  uniforms.jellyfish.value = name === 'jellyfish'
  uniforms.dolphins.value = name === 'dolphins'
  uniforms.school.value = name === 'school'
  uniforms.manta.value = name === 'manta'
  const ocean = ['jellyfish', 'manta', 'school', 'dolphins'].includes(name)
  moteMode.value = ocean ? 1 : name === 'venom' ? 2 : name === 'mega' ? 3 : 0
  motes.geometry.setDrawRange(0, ocean ? 1600 : name === 'mega' ? 6400 : 2304)
  document.querySelectorAll<HTMLElement>('.credit').forEach(el => { el.hidden = true })
  setAssembly(cycle.amount)
  const entry = models.get(name)
  if (entry) {
    cycle.setSceneDuration(entry.duration)
    if (!entry.model) await prepareModel(name)
    if (!entry.model || shape.value !== name) return
    activeModel = entry.model
    swarm.visible = false
    activeModel.swarm.visible = true
    activeModel.reset()
    get(name + 'Credit').hidden = false
    setAssembly(cycle.amount)
    if (name === 'venom') prepareModel('mega')
    if (name === 'mega') prepareModel('blake')
    return
  }
  cycle.setSceneDuration(proceduralDurations.get(name)!)
}
shape.onchange = selectShape
selectShape()

function setAuto(enabled: boolean) {
  automatic = enabled
  auto.setAttribute('aria-pressed', String(enabled))
}
auto.onclick = () => setAuto(!automatic)
assembly.oninput = () => {
  setAuto(false)
  const amount = assembly.valueAsNumber / 100
  cycle.seek(amount)
  setAssembly(amount)
}

function selectMode(index: number) {
  uniforms.pathMode.value = index
  modes.forEach((button, i) => button.setAttribute('aria-pressed', String(index === i)))
  dirty = true
}
modes.forEach((button, i) => { button.onclick = () => selectMode(i) })
setAssembly(0)

function resizeParticles(capacity: number, count: number) {
  // Replay the same sequence so every surviving point keeps its position.
  const seeds = new Float32Array(3 * capacity)
  let seed = 41
  for (let i = 0; i < seeds.length; i++) {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0
    seeds[i] = seed / 4294967296
  }
  const geometry = new THREE.BufferGeometry()
  geometry.setAttribute('position', new THREE.BufferAttribute(seeds, 3))
  geometry.setDrawRange(0, count)
  swarm.geometry.dispose()
  swarm.geometry = geometry
  stand.geometry.setAttribute('position', geometry.getAttribute('position'))
  motes.geometry.setAttribute('position', geometry.getAttribute('position'))
  for (const entry of models.values()) entry.model?.setParticles(geometry)
  dirty = true
}

let settleDensity = 0
function setParticleCount(count: number) {
  if (swarm.geometry.drawRange.count === count) return
  clearTimeout(settleDensity)
  let capacity = swarm.geometry.getAttribute('position')?.count ?? 0
  // Grow in steps while dragging, then release any spare capacity on idle.
  if (count > capacity) {
    capacity = Math.min(1_000_000, Math.max(count, Math.ceil(capacity * 1.5)))
    resizeParticles(capacity, count)
  } else {
    swarm.geometry.setDrawRange(0, count)
  }
  if (count < capacity) settleDensity = window.setTimeout(() => resizeParticles(count, count), 250)
}

function settings() {
  for (const input of panel.querySelectorAll('input')) {
    const n = input.valueAsNumber
    const ratio = (n - Number(input.min)) / (Number(input.max || 100) - Number(input.min))
    input.style.setProperty('--fill', ratio * 100 + '%')
    let value = n + '%'
    if (input.id === 'count') {
      const count = Math.round(10 * 10 ** (n / 100)) * 1000
      setParticleCount(count)
      uniforms.exposure.value = (100000 / count) ** .65
      value = count.toLocaleString('ru-RU')
    } else if (input.id === 'speed') {
      speed = n
      value = n.toFixed(1) + '×'
    } else if (input.id === 'twist' || input.id === 'glow') {
      uniforms[input.id].value = n / 100
    }
    input.setAttribute('aria-valuetext', value)
    input.parentElement!.querySelector('output')!.value = value
  }
  dirty = true
}
panel.oninput = settings
settings()

function fitModels() {
  const width = canvas.clientWidth, height = canvas.clientHeight
  const centerY = height/2 - (height < 500 ? height*.04 : 24)
  const top = panel.hidden ? 0 : get('morph').getBoundingClientRect().bottom
  const bottom = panel.hidden ? height : panel.getBoundingClientRect().top
  const available = Math.max(height*.42, 2*Math.min(centerY-top,bottom-centerY))
  const px = Math.min(available/6.25, width/10.25)
  const worldHeight = 2*camera.position.z*Math.tan(camera.fov*Math.PI/360)/camera.zoom
  // Compensate for the sparser surface without increasing point size.
  models.get('venom')?.model?.fit(Math.min(available/4.28, width/4.15), worldHeight/height, canvas.width/width, 1.45)
  // Frame the body generously, letting the tips of the wings reach past the edges.
  models.get('mega')?.model?.fit(Math.min(height*.27, width/3.34), worldHeight/height, canvas.width/width, 1.34)
  models.get('blake')?.model?.fit(Math.min(available/4.42, width/3.85), worldHeight/height, canvas.width/width, 1.16)
  for (const [name, { span, extent, values }] of mechanisms) {
    const portrait = (name === 'jet' || name === 'dna') && available > width
    values.bank.value = portrait ? -Math.PI/2 : 0
    const unit = portrait ? Math.min(width/extent, available/span) : Math.min(available/extent, width/span)
    if (name === 'dna') {
      const tilt = Math.min(.56, (Math.min(width, available)/unit - 3.55)/11.45)
      values.bank.value = portrait ? Math.PI/2 - tilt : tilt
    }
    values.mechScale.value = unit*worldHeight/height
    values.mechSize.value = canvas.width/width * Math.max(.54, unit/86)
    values.mechLight.value = 1.65 * Math.min(1, (unit/68)**1.5)
  }
  engineUniforms.engineScale.value = px*worldHeight/height
  engineUniforms.enginePointSize.value = canvas.width/width * Math.max(.5,px/155) * 1.96
  engineUniforms.engineBrightness.value = 1.78 * Math.min(1,(px/90)**1.55)
  dirty = true
}

const bloomButton = get('bloom')
let bloom: ReturnType<typeof createBloom> | undefined
function setBloom(enabled: boolean) {
  bloom?.dispose()
  bloom = enabled ? createBloom(canvas.width, canvas.height) : undefined
  bloomButton.setAttribute('aria-pressed', String(enabled))
  dirty = true
}
bloomButton.onclick = () => setBloom(!bloom)

function resize() {
  const width = canvas.clientWidth, height = canvas.clientHeight
  const ratio = Math.min(devicePixelRatio, 1.75, Math.sqrt(3200000/(width*height)))
  renderer.setPixelRatio(ratio)
  renderer.setSize(width, height, false)
  if (bloomButton.getAttribute('aria-pressed') === 'true') setBloom(true)
  camera.aspect = width / height
  camera.zoom = Math.min(1, camera.aspect / 1.35)
  uniforms.wideScale.value = Math.min(1.05, Math.max(1.35, camera.aspect) / 1.56)
  camera.setViewOffset(width,height,0,height < 500 ? height*.04 : 24,width,height)
  uniforms.brightness.value = .88 * Math.min(1, Math.max(.22, Math.min(height / 700, width / 890) ** 1.65))
  uniforms.scale.value = ratio * Math.min(1.45, Math.max(.6, Math.min(height/830, width/1100)))
  fitModels()
}
window.onresize = resize
resize()
// The loaded typeface can change the panel height used to frame the scene.
document.fonts.ready.then(fitModels)

let paused = true
const music = get('music') as HTMLAudioElement
const musicLoop = new MusicLoop()
let musicGain: GainNode | undefined

function setMusicLevel(level: number) {
  if (musicGain) musicGain.gain.value = level
  else music.volume = level
}

function restartMusic() {
  music.currentTime = 0
  if (music.paused) syncMusic()
}

const soundButton = get('sound') as HTMLButtonElement
soundButton.onclick = () => {
  music.muted = !music.muted
  soundButton.setAttribute('aria-pressed', String(!music.muted))
  soundButton.title = music.muted ? 'Включить музыку (M)' : 'Выключить музыку (M)'
}
function syncMusic() {
  if (paused || document.hidden) {
    music.pause()
    return
  }
  // If the speed changed mid-scene, wait for the next free flight to restart.
  if (music.ended) return
  music.play().catch(error => {
    if (error.name !== 'AbortError') console.warn('Фоновая музыка недоступна', error)
  })
}
document.addEventListener('visibilitychange', syncMusic)

const play = get('play')
play.onpointerup = () => play.blur()
function pause(value: boolean) {
  paused = value
  syncMusic()
  play.classList.toggle('paused', value)
  play.title = value ? 'Продолжить (пробел)' : 'Пауза (пробел)'
  get('fps').textContent = value ? 'Пауза' : '— FPS'
}
get('start').onclick = () => {
  intro.hidden = true
  header.hidden = false
  // Mobile browsers may reserve media volume for the hardware buttons.
  music.volume = .5
  if (music.volume !== .5 && window.AudioContext) {
    const audio = new AudioContext()
    musicGain = audio.createGain()
    audio.createMediaElementSource(music).connect(musicGain).connect(audio.destination)
    void audio.resume()
  }
  music.volume = 1
  pause(false)
  // Start audio first: entering fullscreen can consume this tap's activation.
  if (matchMedia('(pointer: coarse) and (hover: none)').matches) void setFullscreen(true)
}
play.onclick = () => pause(!paused)
panel.onreset = () => {
  uniforms.time.value = 0
  musicLoop.reset()
  setMusicLevel(1)
  music.currentTime = 0
  shape.selectedIndex = Array.from(shape.options).findIndex(option => !option.disabled)
  cycle = new Cycle()
  selectShape()
  setAssembly(0)
  setAuto(true)
  selectMode(defaultMode)
  if (!bloom) setBloom(true)
  pause(false)
  requestAnimationFrame(settings)
}
get('settings').onclick = () => {
  panel.hidden = !panel.hidden
  header.classList.toggle('fps-only', panel.hidden)
  get('morph').hidden = panel.hidden
  fitModels()
  get('settings').setAttribute('aria-expanded', String(!panel.hidden))
}
const full = get('full')
full.hidden = !document.fullscreenEnabled
async function setFullscreen(enabled: boolean) {
  if (!document.fullscreenEnabled || enabled === Boolean(document.fullscreenElement)) return
  try {
    if (enabled) await document.documentElement.requestFullscreen({ navigationUI: 'hide' })
    else await document.exitFullscreen()
  } catch {
    // The browser may decline fullscreen. Keep the demo playing in the tab.
  }
}
full.onclick = () => setFullscreen(!document.fullscreenElement)
document.onfullscreenchange = () => {
  full.title = document.fullscreenElement ? 'Выйти из полноэкранного режима (F)' : 'На весь экран (F)'
}
window.onkeydown = e => {
  if (!intro.hidden || e.repeat || e.altKey || e.ctrlKey || e.metaKey) return
  if (e.code === 'Space' && !(e.target instanceof HTMLButtonElement && e.target.matches(":focus-visible"))) {
    e.preventDefault()
    play.click()
  }
  if (e.code === 'KeyM') soundButton.click()
  if (e.code === 'KeyB') bloomButton.click()
  if (e.code === 'KeyH') get('settings').click()
  if (e.code === 'KeyF' && !full.hidden) full.click()
}

let x = 0, y = 0
canvas.onpointerdown = e => {
  canvas.setPointerCapture(e.pointerId)
  x = e.clientX
  y = e.clientY
}
canvas.onpointermove = e => {
  if (!canvas.hasPointerCapture(e.pointerId)) return
  swarm.rotation.y += (e.clientX-x)*.006
  swarm.rotation.x += (e.clientY-y)*.006
  x = e.clientX
  y = e.clientY
  dirty = true
}

// Ease out only the user's rotation during the last two seconds of release.
// The ratio of weights keeps the same curve at any frame rate or demo speed.
function returnView(seconds: number) {
  const left = cycle.remaining
  const rotation = swarm.rotation
  if (left >= 2 || (!rotation.x && !rotation.y)) return
  const weight = (t: number) => t * t * (3 - 2 * t)
  const keep = weight(left / 2) / weight(Math.min(1, (left + seconds) / 2))
  // Don't unwind full turns accumulated during long drags.
  const shortest = (angle: number) => Math.atan2(Math.sin(angle), Math.cos(angle))
  rotation.set(shortest(rotation.x) * keep, shortest(rotation.y) * keep, 0)
}

let last = performance.now(), start = last, frames = 0
function frame(now: number) {
  requestAnimationFrame(frame)
  const dt = now - last
  last = now
  if (paused || dt > 500) {
    start = now
    frames = 0
  }
  const seconds = paused ? 0 : Math.min(dt,100)*.001*speed
  if (!paused) {
    uniforms.time.value += seconds
    if (automatic && (activeModel || !models.has(shape.value))) {
      if (cycle.advance(seconds)) {
        do {
          shape.selectedIndex = (shape.selectedIndex + 1) % shape.options.length
        } while (shape.options[shape.selectedIndex].disabled)
        selectShape()
        musicLoop.onFreeFlight(music.duration - music.currentTime, cycle.remaining, speed)
      } else {
        returnView(seconds)
        setAssembly(cycle.amount)
      }
    }
    musicLoop.advance(seconds, setMusicLevel, restartMusic)
    if (swarm.material === engineMaterial && cycle.amount > 0) animateEngine(seconds)
    const machine = mechanisms.get(shape.value)
    if (machine && cycle.amount > 0) machine.values.running.value += seconds
    if (shape.value === 'watch') syncWatch()
    frames++
    if (now - start >= 800) {
      get('fps').textContent = Math.round(frames*1000/(now-start)) + ' FPS'
      frames = 0
      start = now
    }
  }
  if (!paused || dirty) {
    if (uniforms.dolphins.value) animateDolphinCamera(seconds)
    stand.visible = swarm.material === jet.material && uniforms.assembly.value > .71
    motes.visible = moteMode.value !== 0 && uniforms.assembly.value > .15
    if (motes.visible) motes.rotation.copy(swarm.rotation)
    if (activeModel) {
      let count = swarm.geometry.drawRange.count
      if (shape.value === 'venom') {
        // Ease all three passes down to 80% by mid-assembly and restore
        // the full swarm as the last particles disperse.
        const t = Math.min(1, cycle.amount * 2)
        count -= Math.round(count * .2 * t*t*(3 - 2*t))
      }
      activeModel.swarm.geometry.setDrawRange(0, count)
      activeModel.swarm.rotation.copy(swarm.rotation)
      activeModel.animate(seconds, cycle.amount, pivot)
    }
    renderer.render(scene, camera)
    bloom?.render(renderer, shape.value, uniforms.assembly.value)
  }
  dirty = false
}
requestAnimationFrame(frame)
