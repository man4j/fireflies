import * as THREE from 'three'

// Hand-drawn constellations on a small grid. Each stroke is a list of x,y pairs.
const signs = [
  [[0,-5, 0,5], [-3,3, 0,0, 3,3], [-2,-3, 0,-1, 2,-3]],
  [[-2,-5, -2,5, 3,2, -2,-1], [0,0, 3,-4]],
  [[0,5, 3,1, 0,-2, -3,1, 0,5], [0,2, 0,-5]],
  [[-3,-3, -3,3, 0,0, 3,3, 3,-3], [0,5, 0,-5]],
  [[0,-5, 0,5], [-3,2, 0,5, 3,2], [-3,-1, 0,2, 3,-1]],
  [[-3,4, 2,1, -2,-1, 3,-4], [0,5, 0,-5]],
  [[-3,1, 0,5, 3,1], [0,5, 0,-2, -2,-4], [0,-2, 2,-4]],
  [[-2,5, -2,-5], [-2,1, 3,4], [-2,-2, 2,0, 2,-4]],
  [[-3,5, 0,2, 3,5], [0,2, 0,-5], [-3,0, 0,-3, 3,0]],
  [[-3,-4, 3,3, 0,5, -3,3, 3,-4], [0,1, 0,-5]],
  [[0,5, -3,1, 0,-2, 3,1, 0,5], [-3,-5, 0,-2, 3,-5]],
  [[-3,2, 0,5, 3,2], [0,5, 0,-5], [-3,-2, 3,1]],
  [[-3,-4, -3,3, 3,-3, 3,4], [-2,5, 0,3, 2,5]],
  [[0,5, 0,-5], [-3,3, 0,1, 3,3], [-2,0, 0,-3, 2,0, 0,1]],
]

export function runeGeometry() {
  // Space points by stroke length so short details don't burn out.
  const points = []
  for (const [index, strokes] of signs.entries()) {
    let length = 0
    const segments = []
    for (const path of strokes) {
      for (let i=2; i<path.length; i+=2) {
        const x=path[i-2], y=path[i-1], dx=path[i]-x, dy=path[i+1]-y
        const size=Math.hypot(dx,dy)
        segments.push({ x,y,dx,dy,size,start:length })
        length+=size
      }
    }
    let segment=0
    for (let i=0; i<256; i++) {
      const t=i/256
      while (segment+1<segments.length && segments[segment+1].start<=t*length) segment++
      const {x,y,dx,dy,size,start}=segments[segment]
      const u=(t*length-start)/size
      points.push(x+u*dx, y+u*dy, index+t)
    }
    // A broken arc of stardust between the signs and the figure.
    for (let i=0; i<128; i++) points.push(0,0,index+i/128)
  }
  const geometry=new THREE.BufferGeometry()
  geometry.setAttribute('position',new THREE.BufferAttribute(new Float32Array(points),3))
  return geometry
}
