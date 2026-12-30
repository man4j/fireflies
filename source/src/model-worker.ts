import { unpackModel } from './packed-model'

self.onmessage = async ({ data }: MessageEvent<ArrayBuffer>) => {
  try {
    const stream = new Response(data).body!.pipeThrough(new DecompressionStream('gzip'))
    const bytes = await new Response(stream).arrayBuffer()
    const model = unpackModel(new Uint8Array(bytes))
    self.postMessage(model, { transfer: [model] })
  } catch (error) {
    self.postMessage(String(error))
  }
}
