export async function loadModelData(file: string) {
  const response = await fetch(import.meta.env.BASE_URL + file)
  if (!response.ok) throw Error('Нет данных анимации ' + file)
  const data = await response.arrayBuffer()

  // Keep the current scene moving while the next model is being unpacked.
  const worker = new Worker(new URL('./model-worker.ts', import.meta.url), { type: 'module' })
  try {
    return await new Promise<ArrayBuffer>((resolve, reject) => {
      worker.onmessage = ({ data }) => data instanceof ArrayBuffer ? resolve(data) : reject(Error(data))
      worker.onerror = event => reject(Error(event.message))
      worker.postMessage(data, [data])
    })
  } finally {
    worker.terminate()
  }
}
