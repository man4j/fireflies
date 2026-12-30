import { loadModelData } from './model-data'
import { BufferAttribute, BufferGeometry } from 'three'
import { createSkin } from './particle-skin'

interface Clip {
  name:string
  duration:number
  frames:number
  center:[number,number,number]
  size:[number,number,number]
}

export async function loadCreature(file:string) {
  // One file per creature. Changing clips reuses the geometry and pose texture.
  const data=await loadModelData(file)
  let offset=new DataView(data).getUint32(0,true)
  const {count,particles,stride,clips}: {count:number,particles:number,stride:number,clips:Clip[]} =
    JSON.parse(new TextDecoder().decode(new Uint8Array(data,4,offset-4)))
  function floats(n:number) {
    const values=new Float32Array(data,offset,n)
    offset+=values.byteLength
    return values
  }
  function words(n:number) {
    const values=new Uint16Array(data,offset,n)
    offset+=values.byteLength
    return values
  }
  const vertices=floats(count*12)
  const skin=createSkin(vertices,stride)
  const geometry=new BufferGeometry()
  geometry.setAttribute('position',new BufferAttribute(words(3*particles),3,true))
  geometry.setAttribute('face',new BufferAttribute(words(4*particles),4))
  const library=clips.map(clip=>{
    return {...clip,lo:floats(stride),step:floats(stride),samples:words(clip.frames*stride)}
  })
  if(offset!==data.byteLength) throw Error('Неверный размер анимации')
  function update(clip:typeof library[number],seconds:number) {
    const {duration,frames,lo,step,samples}=clip
    const frame=seconds/duration*(frames-1)
    const start=Math.min(Math.floor(frame),frames-2)
    skin.update(start,frame-start,lo,step,samples)
  }
  return {geometry,library,texture:skin.texture,update,vertices}
}
