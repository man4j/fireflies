// One stroke has a brief squeeze, a slower refill and a glide. Vary the
// clock continuously so the same motion can be scrubbed in either direction.
float strokeClock(float seconds) {
    return .315*seconds + .101*sin(.93*seconds) + .049*sin(1.38*seconds+.6);
}

// Forward thrust peaks just after the rim closes. The camera follows the
// average advance, leaving only the relative surge and slow settling.
float surge(float phase) {
    float x = fract(phase);
    // Split the recovery at the cycle seam to keep position and speed continuous.
    return .5 + smoothstep(.12,.49,x) - smoothstep(.49,1.12,x) - smoothstep(-.51,.12,x);
}

float mantaBeat(float t) {
    return 1.91*t + .32*sin(.82*t) + .14*sin(1.47*t);
}

float dolphinPace(float t) {
    return 1.15*t+.40*sin(.61*t);
}

const float dolphinSpeed = 3.45;
const float schoolSpeed = .55;
