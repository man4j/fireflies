import * as THREE from 'three'
import motion from './swarm-motion.glsl?raw'
import fragmentShader from './swarm.frag?raw'

export function particleLayers(geometry: THREE.BufferGeometry, shader: string,
  uniforms: Record<string,{value:unknown}>, occlude: boolean) {
  const surface={
    uniforms,vertexShader:motion+shader,fragmentShader,transparent:true,
    blending:THREE.AdditiveBlending,depthTest:occlude,depthWrite:false
  } as const
  const swarm=new THREE.Points(geometry,new THREE.ShaderMaterial(surface))
  swarm.frustumCulled=false
  if(occlude) {
    // A depth-only pass keeps more distant particles out of the foreground.
    const mask=new THREE.Points(geometry,new THREE.ShaderMaterial({
      uniforms,defines:{DEPTH_PASS:1},vertexShader:motion+shader,
      fragmentShader:'void main() { if (distance(gl_PointCoord,vec2(.5))>.5) discard; }',
      colorWrite:false,depthWrite:true
    }))
    mask.frustumCulled=false
    mask.renderOrder=-1
    // The complementary depth test draws only the light hidden by the mask.
    const behind=new THREE.Points(geometry,new THREE.ShaderMaterial({
      ...surface,depthFunc:THREE.GreaterDepth,defines:{BEHIND_SURFACE:1}
    }))
    behind.frustumCulled=false
    swarm.add(mask,behind)
    return {swarm,mask,behind}
  }
  return {swarm}
}
