uniform float bank;
const vec3 steel=vec3(.29,.52,.96), frost=vec3(.69,.91,1.);
const vec3 azure=vec3(.025,.56,1.), aqua=vec3(.18,1.,1.);
const vec3 bronze=vec3(1.,.43,.085), flame=vec3(1.,.092,.009);

// Shared by the rotating engine and the instruments around it.
float jetThrust() { return .5-.5*cos(running*.72); }
float jetMotor() { return running-.38*sin(running*.72)/.72; }
float jetYaw() { return -.55-.38*cos(.157*(running-4.)); }

// Fade out before the scanning plane returns to the inlet.
vec2 jetScan(float motor) {
    float phase=fract(motor*.32);
    float pulse=smoothstep(.0,.10,phase)*(1.-smoothstep(.91,1.,phase));
    return vec2(mix(-4.4,3.55,phase),pulse*smoothstep(.71,.99,assembly));
}

vec3 jetPose(vec3 p) {
    p.x+=.54;
    p.xz=rotate(jetYaw())*p.xz;
    p.xy=rotate(.086+bank)*p.xy;
    return p;
}
