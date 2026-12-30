// Regenerate the particle seeds used to pack the models. The third random
// number keeps each colour attached to its original point.
function restoreSeeds(data: ArrayBuffer, offset: number, particles: number) {
  const seeds = new Uint16Array(data, offset, particles * 3)
  let seed = 41
  for (let i = 0; i < seeds.length; i++) {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0
    seeds[i] = seed >>> 16
  }
}

function unpackSkin(bytes: Uint8Array) {
  const header = new DataView(bytes.buffer, bytes.byteOffset).getUint32(0, true)
  const { count, particles } = JSON.parse(new TextDecoder().decode(bytes.subarray(4, header)))
  const offset = header + count * 48
  if (offset + particles * 8 > bytes.length) throw Error('Повреждены данные скелета')
  const data = new ArrayBuffer(bytes.length + particles * 6)
  const output = new Uint8Array(data)
  output.set(bytes.subarray(0, offset))
  restoreSeeds(data, offset, particles)
  output.set(bytes.subarray(offset), offset + particles * 6)
  return data
}

function unpackWalk(bytes: Uint8Array) {
  const [particles, count, frames, , width] = new Float32Array(bytes.buffer, bytes.byteOffset, 6)
  const length = count * frames * 3
  const start = 24 + particles * 8
  if (bytes.length !== start + length * 2 || !(width > 0)) throw Error('Повреждены данные движения')
  const offset = 24 + particles * 14
  const data = new ArrayBuffer(offset + Math.ceil(count * frames / width) * width * 8)
  const output = new Uint8Array(data)
  output.set(bytes.subarray(0, 24))
  restoreSeeds(data, 24, particles)
  output.set(bytes.subarray(24, start), 24 + particles * 6)

  // Undo the spatial difference, then the second time difference. Assignment
  // to Uint16 wraps modulo 65536, reversing the signed 16-bit differences.
  const pixels = new Uint16Array(data, offset)
  const stride = count * 4
  let j = start
  for (let axis = 0; axis < 3; axis++) {
    for (let frame = 0; frame < frames; frame++) {
      let delta = 0
      let i = frame * stride + axis
      for (let v = 0; v < count; v++, i += 4, j++) {
        const word = bytes[j] | (bytes[j + length] << 8)
        delta += (word >>> 1) ^ -(word & 1)
        pixels[i] = delta + (frame ? 2 * pixels[i - stride] : 0)
          - (frame > 1 ? pixels[i - 2 * stride] : 0)
      }
    }
  }
  return data
}

export function unpackModel(bytes: Uint8Array) {
  const tag = new TextDecoder().decode(bytes.subarray(0, 4))
  if (tag === 'VAT1') return unpackWalk(bytes.subarray(4))
  if (tag === 'SKN1') return unpackSkin(bytes.subarray(4))
  throw Error('Неизвестный формат модели')
}
