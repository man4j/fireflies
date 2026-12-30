import * as THREE from 'three'
import { FullScreenQuad } from 'three/addons/postprocessing/Pass.js'

// Threshold is measured on the brightest channel of a 2x2 particle sample.
const free = { threshold: .24, strength: 1.05 }
const ocean = { threshold: .29, strength: .72 }
const characters = { threshold: .38, strength: .42 }
const metal = { threshold: .62, strength: 1.05 }
const noBloom = { threshold: metal.threshold, strength: 0 }
const profiles: Record<string, typeof free> = {
  jellyfish: { threshold: .18, strength: 1.32 },
  dna: { threshold: .16, strength: 1.48 },
  fire: { threshold: .32, strength: 1.35 },
  manta: ocean, school: ocean, dolphins: ocean,
  venom: characters, mega: characters, blake: characters,
  engine: noBloom, watch: noBloom, jet: metal
}

// Keep the original particle pass (including its depth mask) at native resolution.
// Only the light spreading out from the particles needs a blur pyramid.
export function createBloom(width: number, height: number) {
  const frame = new THREE.FramebufferTexture(width, height)
  frame.minFilter = frame.magFilter = THREE.LinearFilter
  const target = (divisor: number) => new THREE.WebGLRenderTarget(
    Math.ceil(width / divisor), Math.ceil(height / divisor), { depthBuffer: false }
  )
  const levels = [4, 8, 16, 32].map(target)
  const halo = target(4)
  const quad = new FullScreenQuad()
  const pass = (uniforms: Record<string, THREE.IUniform>, fragment: string) => new THREE.ShaderMaterial({
    uniforms, depthTest: false, depthWrite: false, blending: THREE.NoBlending,
    vertexShader: `
      varying vec2 coord;
      void main() {
        coord = uv;
        gl_Position = vec4(position.xy, 0., 1.);
      }`,
    fragmentShader: `varying vec2 coord;\n` + fragment
  })

  const threshold = { value: free.threshold }
  const strength = { value: free.strength }
  const reduce = pass({ source: { value: frame }, first: { value: true }, threshold }, `
    uniform sampler2D source;
    uniform bool first;
    uniform float threshold;
    vec3 sampleLight(vec2 offset) {
      vec3 c = texture2D(source, coord + offset).rgb;
      // Use the brightest channel to keep saturated blues and reds luminous.
      return first ? c * smoothstep(threshold, threshold + .30, max(max(c.r, c.g), c.b)) : c;
    }
    void main() {
      vec2 d = 1. / vec2(textureSize(source, 0));
      vec3 light = sampleLight(d) + sampleLight(-d)
                 + sampleLight(vec2(d.x, -d.y)) + sampleLight(vec2(-d.x, d.y));
      gl_FragColor = vec4(light * .25, 1.);
    }`)

  const spread = pass({
    nearLight: { value: levels[1].texture }, midLight: { value: levels[2].texture },
    farLight: { value: levels[3].texture }
  }, `
    uniform sampler2D nearLight, midLight, farLight;
    vec3 blur(sampler2D source) {
      vec2 d = 1.25 / vec2(textureSize(source, 0));
      vec2 x = vec2(d.x, 0.), y = vec2(0., d.y);
      vec3 c = 4. * texture2D(source, coord).rgb;
      c += 2. * (texture2D(source, coord+x).rgb + texture2D(source, coord-x).rgb
               + texture2D(source, coord+y).rgb + texture2D(source, coord-y).rgb);
      c += texture2D(source, coord+x+y).rgb + texture2D(source, coord-x-y).rgb
         + texture2D(source, coord+x-y).rgb + texture2D(source, coord-x+y).rgb;
      return c / 16.;
    }
    void main() {
      vec3 glow = .38 * blur(nearLight) + .34 * blur(midLight) + .28 * blur(farLight);
      gl_FragColor = vec4(glow, 1.);
    }`)

  const combine = pass({ original: { value: frame }, light: { value: halo.texture }, strength }, `
    uniform sampler2D original, light;
    uniform float strength;
    void main() {
      vec4 base = texture2D(original, coord);
      vec3 glow = texture2D(light, coord).rgb;
      // Roll off strong highlights and preserve the canvas backdrop.
      float peak = max(max(glow.r, glow.g), glow.b);
      glow *= .68 + .32 * glow / max(.004, peak);
      glow *= strength / (1. + 2.55 * peak);
      gl_FragColor = vec4(base.rgb + (1. - base.rgb) * glow, base.a);
    }`)

  function draw(renderer: THREE.WebGLRenderer, material: THREE.ShaderMaterial, output: THREE.WebGLRenderTarget | null) {
    renderer.setRenderTarget(output)
    quad.material = material
    quad.render(renderer)
  }
  return {
    render(renderer: THREE.WebGLRenderer, shape: string, assembly: number) {
      // Both ends of every scene share the same light while particles are free.
      const profile = profiles[shape] ?? free
      const t = assembly * assembly * (3 - 2 * assembly)
      threshold.value = free.threshold + t * (profile.threshold - free.threshold)
      strength.value = free.strength + t * (profile.strength - free.strength)
      if (strength.value <= 0) return
      renderer.copyFramebufferToTexture(frame)
      for (let i = 0; i < levels.length; i++) {
        reduce.uniforms.source.value = i === 0 ? frame : levels[i-1].texture
        reduce.uniforms.first.value = i === 0
        draw(renderer, reduce, levels[i])
      }
      draw(renderer, spread, halo)
      draw(renderer, combine, null)
    },
    dispose() {
      frame.dispose()
      for (const level of levels) level.dispose()
      halo.dispose()
      reduce.dispose()
      spread.dispose()
      combine.dispose()
      quad.dispose()
    }
  }
}
