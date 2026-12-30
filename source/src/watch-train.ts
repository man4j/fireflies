// Pitch radius is 0.025 per tooth. Lay out the train around the lower cage.
// Each driven wheel presents a gap to its parent's tooth at their contact.
const wheels: number[] = []
function wheel(x: number, y: number, teeth: number, parent?: number) {
  let phase = 0
  if (parent !== undefined) {
    const [px, py, count, angle] = wheels.slice(parent*4, parent*4+4)
    const line = Math.atan2(y-py, x-px)
    phase = line + Math.PI + ((line-angle)*Math.abs(count)-Math.PI)/Math.abs(teeth)
  }
  wheels.push(x, y, teeth, phase)
}

// The sign sets the direction. Each wheel advances by the same number
// of teeth, with the 42-tooth tourbillon carrying the seconds indication.
wheel(0, -1.31, -42)
wheel(1.581254, -.935487, 23, 0)
wheel(1.61, .389201, -30, 1)
wheel(.57, 1.399597, 28, 2)
wheel(-1.12, .78, -44, 3)
wheel(-1.80, .78-Math.sqrt(1.675**2-.68**2), 23, 4)
wheel(.008, -.006, 11, 4)
export const watchTrain = new Float32Array(wheels)
