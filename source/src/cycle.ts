// Timeline in animation seconds: free flight, assembly, hold, release.
export const free = 3
const flight = 5, assembled = free + flight

export class Cycle {
  private elapsed = 0
  private release = assembled + 5

  // Scene times include free flight and both particle transitions.
  setSceneDuration(seconds: number) {
    const duration = seconds - assembled - flight
    const next = assembled + Math.max(5, duration)
    if (this.elapsed >= this.release) this.elapsed += next - this.release
    else if (this.elapsed >= assembled) this.elapsed = assembled
    this.release = next
  }

  get amount() {
    return Math.max(0, Math.min(1, (this.elapsed - free) / flight, (this.release + flight - this.elapsed) / flight))
  }

  get remaining() {
    return this.release + flight - this.elapsed
  }

  advance(seconds: number) {
    const duration = this.release + flight
    const next = this.elapsed + seconds
    this.elapsed = next % duration
    return next >= duration
  }

  seek(amount: number) {
    this.elapsed = this.elapsed >= this.release ? this.release + flight * (1 - amount) : free + flight * amount
  }
}
