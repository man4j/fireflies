uniform bool manta, school, dolphins;
uniform float wideScale;
#include <dolphins>
#include <school>
#include <jellyfish>
#include <manta>

bool hasWake() {
    return manta || school || dolphins;
}

float wakeStart() {
    return dolphins ? dolphinWakeStart : .84;
}

bool wakeParticle() {
    return hasWake() && position.z > wakeStart();
}

vec3 transition(vec3 start, inout float arrival,
                inout vec3 surfaceColor, inout float intensity) {
    float order;
    vec3 anchor;
    if (dolphins) anchor = min(1.,wideScale) * dolphinsPoint(order, surfaceColor, intensity);
    else if (school) anchor = wideScale * schoolPoint(order, surfaceColor, intensity);
    else if (manta) anchor = mantaPoint(order, surfaceColor, intensity);
    else anchor = jellyfishPoint(order, surfaceColor, intensity);
    // A wake particle respawns at a new position when its light is zero.
    // Fade its displacement too, so no jump is visible during assembly.
    if (wakeParticle() && assembly < 1.) {
        float connected = smoothstep(.5,.82,assembly);
        anchor = mix(start,anchor,max(connected,smoothstep(0.,.12,intensity)));
    }
    return orderedFlight(start, anchor, order, arrival);
}

void main() {
    // The static position attribute holds three independent random seeds.
    float t = time * .32 + .75;
    float id = position.z;
    float dust = smoothstep(.83, 1., id);
    vec3 p = assembly >= 1. ? vec3(0.) : freeSwarm(t, id, dust);
    float arrival = 0., intensity = 1.;
    vec3 surfaceColor = vec3(0.);
    if (assembly > 0.) p = transition(p, arrival, surfaceColor, intensity);

    vec4 view = modelViewMatrix * vec4(p,1.);
    gl_Position = projectionMatrix * view;
    float depth = clamp(7. / -view.z,.45,1.8);
    float light, size;
    swarmLight(p,t,id,dust,depth,light,size);
    opacity = 1.;
    if (wakeParticle()) {
        opacity = mix(1., intensity, smoothstep(.0,.82,arrival));
        intensity = 1.;
    }
    // Keep the departing particle luminous until it blends into the swarm.
    vec3 attached = surfaceColor*intensity*brightness*exposure*depth*(.38+.53*light);
    tint = mix(tint, attached, smoothstep(.0,.82,arrival));
    size *= mix(1., id > wakeStart() ? 1.28 : .95, arrival);
    halo = 1. + 3.8 * glow;
    gl_PointSize = max(1., size * scale * depth) * halo;
}
