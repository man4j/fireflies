import * as THREE from 'three'
import { loadParticleClip } from './particle-clip'
import shader from './venom.vert?raw'
import { createSwarmModel } from './swarm-model'

// A quarter turn fits the seven seconds of the assembled pose.
const quarterTurn = 7

export async function createVenom(shared: Record<string,{value:unknown}>) {
  const { geometry, duration, uniforms } = await loadParticleClip('venom.swarm')
  const stride = { value: 0 }
  const particles = createSwarmModel(shared, { geometry, shader, uniforms: { ...uniforms, stride } })
  let elapsed = 0, orbit = 0
  return {
    ...particles,
    reset() {
      elapsed = orbit = 0
      stride.value = 0
    },
    animate(seconds: number, amount: number, pivot: THREE.Group) {
      elapsed += seconds
      stride.value = elapsed / duration
      if (amount === 1) orbit = (orbit + seconds / quarterTurn) % 4
      // Ease to a side view before release. In manual mode keep orbiting.
      const t = orbit % 1
      const turn = Math.floor(orbit) + t*t*(3 - 2*t)
      const yaw = (turn > 2 ? turn - 4 : turn) * Math.PI / 2
      const weight = amount * amount * (3 - 2*amount)
      pivot.rotation.set(.05 * weight, yaw * weight, 0, 'YXZ')
    }
  }
}
