import * as THREE from 'three'
import demoShader from './swarm-model.glsl?raw'
import { particleLayers } from './particle-layers'

function sampleSurface(base: THREE.BufferGeometry, surface: THREE.BufferGeometry, previous: THREE.BufferGeometry) {
  // Share the free swarm, but keep each model's triangle data independent.
  const geometry = new THREE.BufferGeometry()
  geometry.setAttribute('position', base.getAttribute('position'))
  // The baked triangles are sorted by mesh. Sample across the entire surface
  // even when drawing just the first 10,000 points of the common swarm.
  const source = surface.getAttribute('face')
  const baked = surface.getAttribute('position')
  const seeds = geometry.getAttribute('position')
  const faces = new Uint16Array(seeds.count * 4)
  const anchors = new Uint16Array(seeds.count * 2)
  // Only sample new particles. Copy the prefix so larger arrays can be freed.
  const kept = Math.min(seeds.count, previous.getAttribute('face')?.count ?? 0)
  if (kept) {
    faces.set(previous.getAttribute('face').array.subarray(0, kept * 4))
    anchors.set(previous.getAttribute('anchor').array.subarray(0, kept * 2))
  }
  // Use a coprime stride so each baked sample appears once before repeating.
  let step = Math.round(source.count * .61803398875)
  function gcd(a: number, b: number): number { return b ? gcd(b, a % b) : a }
  while (gcd(step, source.count) !== 1) step++
  const unique = Math.min(seeds.count, source.count)
  for (let i = kept, j = kept * step % source.count; i < unique; i++, j = (j + step) % source.count) {
    for (let k = 0; k < 4; k++) faces[4*i+k] = source.array[4*j+k]
    // Keep colours paired with the exact positions sampled from the texture.
    anchors[2*i] = baked.array[3*j]
    anchors[2*i+1] = baked.array[3*j+1]
  }
  // Extra particles repeat the same triangle order with independent anchors.
  const extra = Math.max(kept, source.count)
  for (let i = extra; i < seeds.count; i += source.count) {
    faces.copyWithin(4*i, 4*(i-source.count), 4*i)
  }
  for (let i = extra; i < seeds.count; i++) {
    anchors[2*i] = seeds.array[3*i] * 65535
    anchors[2*i+1] = seeds.array[3*i+1] * 65535
  }
  geometry.setAttribute('face', new THREE.BufferAttribute(faces, 4))
  geometry.setAttribute('anchor', new THREE.BufferAttribute(anchors, 2, true))
  return geometry
}

export function createSwarmModel(shared: Record<string,{value:unknown}>,
  model: { geometry: THREE.BufferGeometry, uniforms: Record<string,{value:unknown}>, shader: string }) {
  const uniforms = {
    ...shared, transparency: { value: .30 }, ...model.uniforms,
    bodyScale: { value: 1 }, pointScale: { value: 1 }, bodyBrightness: { value: 1 }
  }
  const { swarm, mask, behind } = particleLayers(new THREE.BufferGeometry(), demoShader + model.shader, uniforms, true)
  swarm.visible = false
  return {
    swarm,
    setParticles(base: THREE.BufferGeometry) {
      // The depth mask and both colour passes share a single set of buffers.
      const geometry = sampleSurface(base, model.geometry, swarm.geometry)
      swarm.geometry.dispose()
      swarm.geometry = geometry
      if (mask) mask.geometry = geometry
      if (behind) behind.geometry = geometry
    },
    fit(px: number, worldPerPixel: number, ratio: number, gain = 1.3) {
      uniforms.bodyScale.value = px * worldPerPixel
      uniforms.pointScale.value = ratio * Math.max(.47, px/170)
      uniforms.bodyBrightness.value = gain * Math.min(1, (px/112)**1.6)
    },
  }
}
