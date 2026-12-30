import { loadModelData } from './model-data'
import * as THREE from 'three'

// Shared packed particle samples and animated vertex positions.
export async function loadParticleClip(file:string) {
  const data=await loadModelData(file)
  const header=new Float32Array(data,0,6)
  const [particles,count,frames,duration,width,metadata]=header
  if (!(particles>0 && count>0 && frames>0 && duration>0 && width>0) ||
    data.byteLength !== header.byteLength + particles*14 + Math.ceil(count*frames/width)*width*8) {
    throw Error('Некорректные данные анимации')
  }
  const seeds=new Uint16Array(data,header.byteLength,3*particles)
  const faces=new Uint16Array(data,header.byteLength+seeds.byteLength,4*particles)
  const pixels=new Uint16Array(data,header.byteLength+seeds.byteLength+faces.byteLength)
  const texture=new THREE.DataTexture(pixels,width,pixels.length/(width*4),THREE.RGBAIntegerFormat,THREE.UnsignedShortType)
  texture.needsUpdate=true
  const geometry=new THREE.BufferGeometry()
  geometry.setAttribute('position',new THREE.BufferAttribute(seeds,3,true))
  geometry.setAttribute('face',new THREE.BufferAttribute(faces,4))
  return { geometry,duration,uniforms:{
    poses:{value:texture},clip:{value:new THREE.Vector3(count,frames,metadata)}
  }}
}
