import * as THREE from 'three'
import { loadCreature } from './creature-motion'
import { createSwarmModel } from './swarm-model'
import { createSkin } from './particle-skin'
import { particleLayers } from './particle-layers'
import shader from './wyvern.vert?raw'
import breathShader from './wyvern-breath.vert?raw'

export const wyvernDuration = 14

export async function createWyvern(shared: Record<string,{value:unknown}>) {
  const {geometry:surface, texture, library, update, vertices} = await loadCreature('mega.swarm')
  const idle = library.find(clip => clip.name === 'Idle')
  if (!idle) throw Error('Нет анимации Idle')
  const uniforms = {
    pose:{value:texture}, breathPhase:{value:-1},
    center:{value:new THREE.Vector3(...idle.center)}, zoom:{value:4/idle.size[1]}
  }
  const particles = createSwarmModel(shared, {geometry:surface, shader, uniforms})
  // Sample only the tongue base, tip and upper lip of mega.swarm. The small
  // path texture lets the GPU retrieve past poses without a frame history.
  const jaw = new Float32Array(3*12)
  for (const [i, id] of [4438, 4448, 4120].entries()) {
    jaw.set(vertices.subarray(12*id, 12*(id+1)), i*12)
  }
  const skin = createSkin(jaw, idle.lo.length)
  const path = new Float32Array(idle.frames*12)
  for (let frame=0; frame<idle.frames; frame++) {
    const start = Math.min(frame, idle.frames-2)
    const pixels = skin.update(start, frame-start, idle.lo, idle.step, idle.samples)
    path.set(pixels.subarray(0,12), frame*12)
  }
  const mouthPath = new THREE.DataTexture(path, 3, idle.frames, THREE.RGBAFormat, THREE.FloatType)
  mouthPath.needsUpdate = true
  const breathTime = {value:0}
  const breath = particleLayers(new THREE.BufferGeometry(), breathShader, {
    ...particles.swarm.material.uniforms, mouthPath:{value:mouthPath}, period:{value:idle.duration}, breathTime
  }, false).swarm
  breath.material.depthTest = true
  breath.geometry.setDrawRange(0, 8000)
  particles.swarm.add(breath)
  let orbit = 0
  let assembledAt: number | undefined
  return {
    ...particles,
    setParticles(base: THREE.BufferGeometry) {
      particles.setParticles(base)
      breath.geometry.setAttribute('position', base.getAttribute('position'))
    },
    reset() {
      breathTime.value = orbit = 0
      assembledAt = undefined
    },
    animate(seconds: number, amount: number, pivot: THREE.Group) {
      breathTime.value += seconds
      update(idle, breathTime.value % idle.duration)
      // The Idle animation already runs in free flight. Wait for a complete
      // dragon before the first breath, then let the last embers drift away.
      if (amount === 1) assembledAt ??= breathTime.value
      if (amount < .75) assembledAt = undefined
      uniforms.breathPhase.value = assembledAt === undefined ? -1 : (breathTime.value - assembledAt - .55) % 3.8
      breath.visible = amount > .75 && uniforms.breathPhase.value >= 0 && uniforms.breathPhase.value < 3.12
      if (amount === 1) orbit = (orbit + seconds) % wyvernDuration
      // The baked pose starts 31° off centre. Ease across the front and back.
      const arc = .5 - .5*Math.cos(2*Math.PI*orbit/wyvernDuration)
      pivot.rotation.y = -1.02 * arc * amount*amount*(3-2*amount)
    }
  }
}
