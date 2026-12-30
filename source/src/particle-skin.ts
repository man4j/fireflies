import { DataTexture, FloatType, RGBAFormat } from 'three'

// Interpolate packed joint transforms once, then skin the original vertices.
// Each particle samples its own point on the resulting moving triangle.
export function createSkin(vertices:Float32Array,stride:number) {
  const count=vertices.length/12
  const matrices=new Float32Array(stride)
  const pixels=new Float32Array(256*Math.ceil(count/256)*4)
  const texture=new DataTexture(pixels,256,pixels.length/1024,RGBAFormat,FloatType)
  function update(start:number,blend:number,lo:Float32Array,step:Float32Array,samples:Uint16Array) {
    for(let i=0,j=start*stride;i<stride;i++,j++){
      matrices[i]=lo[i]+step[i]*(samples[j]*(1-blend)+samples[j+stride]*blend)
    }
    for(let i=0,v=0;i<vertices.length;i+=12,v+=4) {
      const x=vertices[i], y=vertices[i+1], z=vertices[i+2]
      let px=0, py=0, pz=0
      for(let k=i+4;k<i+8;k++) {
        const w=vertices[k+4]
        if(!w) continue
        const m=12*vertices[k]
        px+=w*(x*matrices[m]+y*matrices[m+1]+z*matrices[m+2]+matrices[m+3])
        py+=w*(x*matrices[m+4]+y*matrices[m+5]+z*matrices[m+6]+matrices[m+7])
        pz+=w*(x*matrices[m+8]+y*matrices[m+9]+z*matrices[m+10]+matrices[m+11])
      }
      pixels[v]=px
      pixels[v+1]=py
      pixels[v+2]=pz
      pixels[v+3]=vertices[i+3]
    }
    texture.needsUpdate=true
    return pixels
  }
  return {texture,update}
}
