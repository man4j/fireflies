uniform float phaseOffsets[4];
uniform float engineYaw, engineScale, enginePointSize, engineBrightness;

const float perspective=.28;

mat3 engineOrientation() {
    float c=cos(engineYaw), s=sin(engineYaw);
    mat3 yaw=mat3(c,0.,-s, 0.,1.,0., s,0.,c);
    float tilt=.19;
    return mat3(1.,0.,0., 0.,cos(tilt),sin(tilt), 0.,-sin(tilt),cos(tilt))*yaw;
}

void main() {
    // The density slider adds 1000 points at a time. Every batch contains
    // all four cylinders, with neighbouring vertices grouped by engine part.
    int slot=gl_VertexID%1000;
    int index=slot%4;
    float sampleIndex=float(slot/4)+position.z;
    float id=sampleIndex<218. ? sampleIndex/218. : .36+.16*(sampleIndex-218.)/32.;
    // Spend one fifth of the gas samples on the rotating crank webs and
    // counterweights. Keep the whole gas trajectory and the ignition spark.
    if (id>=.74 && id<.992) {
        float u=(id-.74)/.252;
        id=u<.2 ? mix(.058,.135,u/.2) : mix(.74,.992,(u-.2)/.8);
    }
    vec2 cylinderInfo=vec2(float(index),phaseOffsets[index]);
    float order, alpha;
    vec3 color;
    vec3 p=enginePoint(id,cylinderInfo,engineOrientation(),engineScale*perspective,order,color,alpha)*engineScale;

    float t=time*.32+.75;
    float dust=smoothstep(.83,1.,position.z);
    float arrival=1.;
    if(assembly<1.) {
        vec3 start=freeSwarm(t,position.z,dust);
        p=orderedFlight(start,p,order,arrival);
    }
    vec4 view=modelViewMatrix*vec4(p,1.);
    // Use a shallower perspective on the long block, leaving the camera fixed.
    view.z=mix(view.z,-7.+(view.z+7.)*perspective,arrival);
    gl_Position=projectionMatrix*view;
    float depth=clamp(7./-view.z,.45,1.8);
    float light=fract(id*251.73);
    float gain=.27+.54*light;
    if (id<.74) {
        // Separate the moving silver linkage from the darker blue shaft.
        float luma=dot(color,vec3(.21,.72,.07));
        float peak=max(color.r,max(color.g,color.b));
        gain=(.51+.32*light)/(1.+.70*peak);
        if (id<.16) {
            color=luma*vec3(.48,.70,.99);
        } else if (id<.36) {
            color=luma*vec3(.89,.95,1.);
            if (id<.203) gain*=1.8;
            if (id>=.235 && id<.332) gain*=2.15;
        } else {
            color=mix(color,luma*vec3(.8,.95,1.08),.60);
            if (id<.52) alpha*=.60;
        }
    } else if (id<.992) gain*=.88;
    vec3 attached=color*engineBrightness*exposure*gain*depth;
    float size=max(1.,enginePointSize*(1.12+.94*light)*depth);
    halo=1.+2.65*glow;
    opacity=alpha;
    if(id>.74 && fract(id*11317.)<.087) {
        halo*=3.;
        opacity*=.2;
    }
    if(arrival<1.) {
        float freeLight, freeSize;
        swarmLight(p,t,position.z,dust,depth,freeLight,freeSize);
        float blend=smoothstep(0.,.88,arrival);
        tint=mix(tint,attached,blend);
        halo=mix(1.+3.8*glow,halo,blend);
        size=mix(max(1.,freeSize*scale*depth),size,blend);
        opacity=mix(1.,opacity,blend);
    } else {
        tint=attached;
    }
    if(opacity<=0.) gl_Position=vec4(2.,2.,2.,1.);
    gl_PointSize=halo*size;
}
