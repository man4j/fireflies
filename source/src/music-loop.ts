import { free } from './cycle'

// Use the last free interval that leaves time to fade out before the track ends.
const down = free * .6

export class MusicLoop {
  private elapsed = free
  private rewound = false

  onFreeFlight(remainingMusic: number, remainingScene: number, speed: number) {
    if (remainingMusic <= (remainingScene + down) / speed + .5) {
      this.elapsed = 0
      this.rewound = false
    }
  }

  reset() {
    this.elapsed = free
  }

  advance(seconds: number, volume: (level: number) => void, restart: () => void) {
    if (this.elapsed >= free) return
    this.elapsed = Math.min(free, this.elapsed + seconds)
    if (!this.rewound && this.elapsed >= down) {
      volume(0)
      restart()
      this.rewound = true
    }
    const t = this.rewound ? (this.elapsed - down) / (free - down) : 1 - this.elapsed / down
    volume(t * t * (3 - 2 * t))
  }
}
