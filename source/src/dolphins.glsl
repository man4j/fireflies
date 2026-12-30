// From the tip of the beak (0) to the tail joint (1). The rounded
// forehead rises above the lower jaw before blending into the back.
vec2 dolphinSection(float s) {
    float beak = sqrt(1.-exp(-88.*s));
    float brow = smoothstep(.062,.164,s);
    float taper = smoothstep(.34,1.,s);
    float top = .078*beak+.032*smoothstep(.01,.113,s)+.209*brow+.178*smoothstep(.108,.37,s)-.33*taper;
    float belly = .090*beak+.175*smoothstep(.018,.331,s)-.255*taper;
    return vec2(top,belly);
}

// The two jaws share a curved lip line. Rotate the chin about the
// corner of the mouth before aligning the head with the spine.
const float jawJoint = .167;
const float eyeStation = .196;
const float dolphinLength = 3.82;

float dolphinLip(float s) {
    return -.051-.027*smoothstep(0.,.068,s)+.060*smoothstep(.066,jawJoint,s);
}

float dolphinMiddle(vec2 section, float s) {
    return .5*(section.x-section.y)-.09+.039*(1.-smoothstep(0.,.094,s));
}

void dolphinJaw(inout vec3 p, float s, float partner, float t, bool lower) {
    if (!lower || s >= jawJoint) return;
    float phase = 1.4*t-.4+.82*partner+.38*sin(.85*t);
    float opening = smoothstep(.51,1.,cos(phase))*(.86+.14*sin(.74*t+partner));
    float angle = -.35*opening*(1.-smoothstep(.12,jawJoint,s));
    vec2 lever = vec2((jawJoint-s)*dolphinLength,p.y-dolphinLip(jawJoint));
    p.xy += rotate(angle)*lever-lever;
}

// Offset the two swimmers by half a turn. Delay the orbit along the
// spine, so each nose leads the turn and the flukes follow it through.
vec3 dolphinPose(vec3 p, float s, float partner, float t, float pace, float beat) {
    float burst = smoothstep(-.52,.92,cos(pace));
    float orbit = 1.07*t+.215*sin(pace)+.18*sin(.59*t);
    float angle = orbit - (1.25+.36*burst)*(s-.44)+.12*partner*sin(1.6*t);
    float a = partner*cos(angle), b = partner*sin(angle);
    // Give each pass its own smooth rhythm, independent of the orbital speed.
    float pass = sin(.74*t+.22*sin(.61*t));
    float lead = partner*.66*pass;
    float radius = .86+.10*sin(.76*t);
    // Lean in when already level, without pulling either body into place.
    float facing = cos(orbit+.65);
    float play = (.5-.5*cos(pace))*facing*facing*(1.-pass*pass);
    float lean = play*(1.-smoothstep(0.,.49,s));
    // A bend travels along the whole spine. Orient the cross sections
    // using the slope of that same wave so the fins follow the body.
    float stroke = beat - 5.3*s;
    float q = clamp((s-.35)/.65,0.,1.);
    float tail = q*q*(3.-2.*q);
    float kick = .21+.12*burst;
    float amplitude = .128+kick*tail;
    float slope = (5.3*amplitude*cos(stroke)-kick*6.*q*(1.-q)*sin(stroke)/.65)/dolphinLength;
    p.xy = rotate(atan(slope))*p.xy;
    p.y += amplitude*sin(stroke);
    float roll = mix(-(.14+.15*burst)*b+.28*sin(1.2*t+1.1*partner),.60+.21*sin(beat-3.),tail);
    p.yz = rotate(roll)*p.yz;
    p.xy = rotate(-.35*b-.44*lean*a)*p.xy;
    p.xz = rotate(.46*a-.46*lean*b)*p.xz;
    p += vec3(2.15-dolphinLength*s+lead,(radius-.61*lean)*a,(1.22-.63*lean)*b);
    p.y += .09*sin(.91*t);
    return p;
}

// A single sparse wake shared across the full width of each body.
const float dolphinWakeStart = .96;

vec3 dolphinsPoint(out float order, out vec3 color, out float intensity) {
    float partner = position.x < .5 ? -1. : 1.;
    float u = fract(2.*position.x);
    float v = position.y;
    bool wake = position.z > dolphinWakeStart;
    // Preserve the relative proportions of the body and fins.
    float seed = wake ? position.z : position.z * (.84 / dolphinWakeStart);
    float side = v < .5 ? -1. : 1.;
    float h = abs(v*2.-1.);
    float grain = fract(157.31*seed);
    float lifetime = 2.05+.6*grain;
    float age = wake ? fract(u+time/lifetime) : 0.;
    // A particle keeps the swimmer's pose at the moment it left the flank.
    float t = time - lifetime*age;

    float pace = dolphinPace(t);
    float beat = (4.12+.14*partner)*t+1.05*sin(pace)+.64*partner+.29*sin(1.72*t+partner);
    vec3 back = partner > 0. ? vec3(.11,.23,.95) : vec3(.67,.10,.55);
    vec3 flank = partner > 0. ? vec3(.04,.77,1.) : vec3(1.,.34,.24);
    vec3 pearl = partner > 0. ? vec3(.57,1.,1.) : vec3(1.,.85,.54);
    vec3 p;
    float s;
    intensity = 1.;

    if (seed < .569) {
        s = 1.-pow(1.-u,.74);
        float angle = 3.141593*(h-.5);
        float y = sin(angle), z = cos(angle);
        vec2 section = dolphinSection(s);
        float radius = .5*(section.x+section.y);
        float middle = dolphinMiddle(section,s);
        p = vec3(0.,middle+radius*y,side*.92*radius*z);

        // A pale blaze sweeps up the sides from the chin to the tail.
        float line = -.33+.23*sin(8.*s)-.17*sin(15.*s);
        float sheen = .5+.5*cos(17.*s-2.*y-1.6*t);
        color = mix(flank,back,smoothstep(-.30,.60,y));
        color = mix(color,pearl,.81*(1.-smoothstep(line-.22,line+.06,y)));
        color += pearl*(1.-smoothstep(.01,.13,abs(y-line)))*.68;
        color *= (.65+.29*sheen)*(.38+.62*smoothstep(-.42,.28,side*z*modelViewMatrix[2].z));
        // The spots use skin coordinates, so they stay fixed through a turn.
        vec2 cell = vec2(39.*s,9.*angle+.62*sin(36.*s));
        vec2 jitter = fract(mat2(.371,.793,.632,.418)*floor(cell)+.17*partner);
        float dist = length(fract(cell)-.5+.45*(jitter-.5));
        float spot = 1.-smoothstep(.10,.31,dist);
        color += 1.45*pearl*spot*step(.33,jitter.x)*smoothstep(.15,.32,s)*smoothstep(-.30,.45,y);

        color *= .65+.35*smoothstep(.03,.16,s);
        float mouth = p.y-dolphinLip(s);
        color *= 1.-.94*(1.-smoothstep(.008,.022,abs(mouth)))*(1.-smoothstep(.134,jawJoint,s));
        float eye = length(vec2((s-eyeStation)*dolphinLength,p.y-.036));
        color *= .04+.96*smoothstep(.048,.078,eye);
        dolphinJaw(p,s,partner,t,mouth < 0.);
        order = .83*s;
    } else if (seed < .57) {
        // Tiny glints on the skin, within the dark eye patches.
        s = eyeStation;
        vec2 section = dolphinSection(s);
        p = vec3(.034*(u-.5),.036+.032*(h-.5),side*.46*(section.x+section.y));
        color = pearl*.79*smoothstep(-.30,.3,side*modelViewMatrix[2].z);
        order = .83*s;
    } else if (seed < .584) {
        // Inner surfaces close the lips when viewed from above or below.
        s = jawJoint*u;
        vec2 section = dolphinSection(s);
        float lip = dolphinLip(s);
        float y = lip-dolphinMiddle(section,s);
        float radius = .5*(section.x+section.y);
        float width = .92*sqrt(max(0.,radius*radius-y*y));
        bool lower = grain < .5;
        p = vec3(0.,lip+(lower ? -.007 : .007),side*h*width);
        dolphinJaw(p,s,partner,t,lower);
        color = mix(back,pearl,smoothstep(.85,1.,h))*.32;
        order = .83*s;
    } else if (seed < .635) {
        // Swept dorsal fin.
        s = .48;
        float rise = 1.-sqrt(u);
        float chord = .63*sqrt(1.-rise)*(1.-.65*rise);
        p = vec3(.30-.54*rise+.10*sin(3.14*rise)-chord*v,
                 .29+.48*rise,.052*side*grain*(1.-rise));
        color = mix(back,flank,rise)*.58;
        order = .40;
    } else if (seed < .723) {
        // Pectoral fins spread independently as the pair bank.
        s = .302;
        float reach = 1.-pow(1.-u,.63);
        float tuck = .5+.5*cos(beat-1.6-.62*reach+side*.36);
        float sweep = .64+.15*sin(1.91*t+side+.8*partner);
        float extension = reach*(.80-.39*tuck);
        float chord = (.26+.12*sin(3.14*reach))*sqrt(1.-reach)*(h-.5);
        p = vec3(-(.49+.33*tuck)*reach-.12*reach*reach+.80*chord,
                 -.092-extension*sin(sweep)+.048*(grain-.5)-.63*chord,
                 side*(.24+extension*cos(sweep)));
        float facing = smoothstep(-.48,.24,side*modelViewMatrix[2].z);
        color = mix(back,pearl,.46-.28*reach)*(.08+.63*facing)*(1.-.39*tuck);
        order = .25+.16*reach;
    } else if (!wake) {
        s = 1.;
        float span = 1.-pow(1.-u,.62);
        float front = .12-.61*pow(span,1.65);
        float rear = -.16-.355*(1.-exp(-6.*span))+.139*sin(3.14*span);
        rear = mix(rear,front,smoothstep(.56,1.,span));
        p = vec3(mix(front,rear,h),.055*span*span+.038*(grain-.5),side*.72*span);
        p.xy = rotate(-.27*sin(beat-5.3)*span)*p.xy;
        color = mix(back,flank,span)+pearl*(.10+.56*smoothstep(.82,1.,h));
        order = .83+.17*span;
    } else {
        // Emit around the torso, never from the flukes. Let the wake widen
        // gently as it drifts away, without converging at the tail joint.
        s = .14+.54*fract(813.7*seed);
        vec2 section = dolphinSection(s);
        float angle = TAU*v+partner*age;
        float spread = .5*(section.x+section.y)+.05+.22*grain*grain+.21*age;
        p = vec3(0.,dolphinMiddle(section,s)+spread*sin(angle),spread*cos(angle));
        intensity = smoothstep(0.,.085,age)*(1.-smoothstep(.26,1.,age));
        color = mix(flank,pearl,grain)*(.88+.84*pow(grain,4.));
        order = mix(.34,.83*s,intensity);
    }
    vec3 point = dolphinPose(p,s,partner,t,pace,beat);
    point.x -= dolphinSpeed*lifetime*age;
    color *= 1.-.18*point.z;
    // Leave room for both wakes in the opening side view.
    return point*.9 + vec3(.38,0.,0.);
}
