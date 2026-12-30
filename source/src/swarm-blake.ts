import type * as THREE from 'three'
import { loadParticleClip } from './particle-clip'
import { createSwarmModel } from './swarm-model'
import { particleLayers } from './particle-layers'
import { runeGeometry } from './comet-runes'
import runeShader from './comet-runes.vert?raw'
import shader from './blake.vert?raw'

export async function createBlake(shared: Record<string,{value:unknown}>) {
  const clip = await loadParticleClip('blake.swarm')
  const stride = { value: 0 }
  const uniforms = { ...clip.uniforms, stride }
  const particles = createSwarmModel(shared, { geometry: clip.geometry, shader, uniforms })
  const runeSteps = { value: 0 }
  const runes = particleLayers(runeGeometry(), runeShader, {
    ...particles.swarm.material.uniforms, runeSteps
  }, false).swarm
  runes.material.depthTest = true
  particles.swarm.add(runes)
  let firstStep: number | undefined
  return {
    ...particles,
    reset() {
      stride.value = 0
      firstStep = undefined
    },
    animate(seconds: number, amount: number, pivot: THREE.Group) {
      stride.value += seconds / clip.duration
      // The leading foot lands at frames 3 and 21 of the 36-frame walk.
      const step = 2 * stride.value - 3/18
      if (amount >= .94) firstStep ??= Math.ceil(step)
      if (amount <= .82) firstStep = undefined
      runeSteps.value = firstStep === undefined ? -1 : step - firstStep
      runes.visible = runeSteps.value >= 0
      // Ease into the preview angle and return to the shared free swarm.
      const weight = amount * amount * (3 - 2*amount)
      pivot.rotation.set(.04 * weight, -.38 * weight, 0, 'YXZ')
    }
  }
}
