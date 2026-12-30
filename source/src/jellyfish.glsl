float squeeze(float phase) {
    float x = fract(phase);
    return smoothstep(.025,.215,x) * (1.-smoothstep(.245,.81,x));
}

// Polar angle and distance down the bell are shared by the rim and roots.
vec3 bell(float a, float u, float phase, float power) {
    float edge = u*u*u*u;
    float wave = phase - .065*u - .013*edge*sin(3.*a+time);
    float pulse = power*squeeze(wave);
    float curl = power*squeeze(wave-.048);
    float scallop = cos(16.*a + .32*sin(TAU*phase));
    float theta = u * (1.44 + .34*pulse) + .46*edge*curl;
    float radius = (1.24 - .29*pulse) * sin(theta)
                 * (1. + .025*cos(8.*a)*u + .035*scallop*edge);
    float height = .67 + (.61 + .32*pulse)*cos(theta) + .048*edge*scallop;
    return vec3(radius*cos(a), height, radius*sin(a));
}

// Signals travel down each strand, so its tip follows the bell with a delay.
vec3 jellyfishPoint(out float order, out vec3 color, out float sparkle) {
    float phase = strokeClock(time);
    float power = .87 + .12*sin(time*1.12) + .054*cos(time*.58);
    float beat = TAU*phase;
    float trail = 0.;
    float seed = position.z;
    float a = TAU*position.x;
    float u = position.y;
    float spin = TAU*fract(seed*237.31);
    float random = fract(seed*107.37);
    bool drifting = seed > .84;
    float group = drifting ? fract(seed*43.91) : seed/.84;
    // A continuous return path prevents a drifting mote from jumping between
    // the free swarm and the bell when it crosses the assembly boundary.
    float travel = .5 - .5*cos(TAU*(u + time*(.066 + .04*random)));
    if (drifting) u = travel;

    vec3 cyan = vec3(.12,.79,1.);
    vec3 violet = vec3(.53,.21,1.);
    vec3 rose = vec3(1.,.24,.55);
    vec3 gold = vec3(1.,.61,.3);
    vec3 p;
    if (group < .45) {
        // Translucent dome, meridian ribs and a folded luminous hem.
        // Concentrate a thin second layer at the scalloped lower edge.
        u = group < .055 ? .96 + .04*u : sqrt(u);
        bool rib = group > .35;
        if (rib) {
            a = TAU*floor(position.x*16.)/16. + .016*sin(spin) + .055*sin(5.*u + beat*.4);
        }
        p = bell(a,u,phase,power);
        p.y += .026*sin(spin);
        if (group >= .055 && group < .12) p.xz *= .91 + .06*random;
        order = .39*u;
        float rim = smoothstep(.72,1.,u);
        color = mix(cyan, violet, smoothstep(.1,.88,u));
        color = mix(color, rose, rim);
        if (rib) color = mix(color,vec3(.39,.84,1.),.65);
        color *= rib ? 1.12 : .94;
        if (group < .055) color = mix(rose,gold,.4)*1.32;
        if (drifting) p += normalize(vec3(p.x,1.3*(1.-u),p.z)) * (.06+.41*random);
    } else {
        bool inner = group < .66;
        float count = inner ? 5. : 48.;
        float strand = floor(position.x*count);
        a = TAU*strand/count;
        float variety = fract(strand*.618034 + .21);
        float reach = inner ? 1.48+.65*variety : 1.95+1.47*variety;
        float s = reach*u;
        trail = s*(.34+.16*variety);
        float delayed = strokeClock(time-trail);
        float lag = TAU*delayed;
        float recoil = squeeze(delayed-.32);
        p = bell(a,1.,delayed,power);
        // Attenuate the rim displacement along the strand. The tips are
        // still adrift while the bell draws water in for the next thrust.
        p.y = mix(p.y,.62,smoothstep(0.,2.4,s)*.78);
        p.xz *= 1. + .16*u*recoil;
        if (inner) {
            // Ruffled ribbons inside the finer, trailing tentacles.
            float fold = 22.*s + 1.7*sin(11.*s - lag) + a - time;
            float width = (.16 + .056*sin(fold)) * (1.-.72*u);
            float across = (2.*random-1.)*width;
            float angle = a + 2.1*s + .48*sin(lag);
            p.xz *= .24;
            p.xz += across*vec2(cos(angle),sin(angle)) + .065*vec2(sin(fold),cos(fold));
            p.y += .06*sin(spin);
            color = mix(gold,rose,u) * .67;
        } else {
            p.xz *= 1. - .35*smoothstep(.0,1.65,s);
            p.xz += (.008+.008*u)*vec2(cos(spin),sin(spin));
            color = mix(mix(rose,violet,.68*variety),cyan,smoothstep(.1,.96,u));
            float filament = mod(strand,2.) == 0. ? 1.45 : .68;
            color *= filament*(1.-.28*u);
        }
        // The last part curls outwards on recovery and unrolls on the kick.
        // Bend the last third along an arc of constant length. The free ends
        // can turn upwards without pulling the entire strand into the bell.
        float tip = max(0., u-.62);
        float bend = (.42 + (4.1 + 2.9*variety)*recoil);
        float angle = tip*bend;
        float radius = reach/bend;
        p.y -= s - tip*reach + radius*sin(angle);
        p.xz += radius*(1.-cos(angle))*vec2(cos(a+.7),sin(a+.7));
        p.xz += min(s,1.) * vec2(.12*sin(lag+3.*a), .13*cos(lag+2.*a));
        p.xz += s * vec2(.11*sin(1.75*s-time*1.18), .12*cos(1.67*s-time));
        if (drifting) p.xz += (.09+.52*random)*vec2(cos(spin+time),sin(spin+time));
        order = .39 + .61*s/3.42;
    }

    // A passing flash follows each contraction.
    float flash = pow(.5+.5*cos(beat - 10.*order),8.);
    color *= .8 + .65*flash;
    sparkle = 1.;
    if (drifting) {
        p.xz = rotate(.25*sin(time+spin)) * p.xz;
        color = mix(color,vec3(.68,.89,1.),.52);
        sparkle = (.38 + .62*sin(3.14159265*travel))
                * (.55+.77*pow(.5+.5*sin(time*3.+spin),4.));
    }
    float follow = time - .63*trail;
    float kick = surge(strokeClock(follow));
    p.y += .20 + .56*power*kick + .12*sin(follow*.65);
    p.yz = rotate(-.27+.21*sin(follow*.57)+.08*kick)*p.yz;
    p.xy = rotate(-1.09+.16*sin(follow*.48)+.09*sin(follow*1.07))*p.xy;
    p.x += .23*sin(.43*follow);
    p.y += .11*cos(.78*follow);
    return p * .93;
}
