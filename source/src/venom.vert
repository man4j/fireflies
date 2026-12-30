uniform highp usampler2D poses;
uniform vec3 clip;
uniform float stride, transparency;
attribute vec4 face;
const float distanceToCenter=7.;

vec3 vertexAt(int index) {
    int width=textureSize(poses,0).x;
    return vec3(texelFetch(poses,ivec2(index%width,index/width),0).xyz)*(4./65535.)-2.;
}
vec3 jointPoint(float v,int current,int next,float blend) {
    return mix(vertexAt(current+int(v)),vertexAt(next+int(v)),blend);
}
vec3 pigment(int packedColor) {
    return vec3(packedColor>>11,(packedColor>>5)&63,packedColor&31)/vec3(31.,63.,31.);
}

void main() {
    float u=position.x, v=position.y, id=position.z;
    float light=fract(id*251.73), alpha=1., order;
    vec3 p,color;
    float radius=1.;
    if(id<.93) {
        float frame=fract(stride)*clip.y;
        int current=int(frame)*int(clip.x);
        int next=((int(frame)+1)%int(clip.y))*int(clip.x);
        vec3 a=jointPoint(face.x,current,next,fract(frame));
        vec3 b=jointPoint(face.y,current,next,fract(frame));
        vec3 c=jointPoint(face.z,current,next,fract(frame));
        p=mix(a,mix(b,c,anchor.y),sqrt(anchor.x));
        vec3 n=normalize(cross(b-a,c-a));
        vec3 normal=normalMatrix*n;
        float facing=normal.z;
        float rim=1.-abs(facing);
        vec3 rgb=pigment(int(face.w));
        float ivory=smoothstep(.35,.55,min(rgb.r,rgb.g));
        float crimson=smoothstep(.08,.26,rgb.r-rgb.g);
        float key=max(0.,dot(normal,vec3(-.57,.79,.22)));
        vec3 glint=mix(vec3(.26,.64,1.),vec3(.42,.34,1.),smoothstep(-.4,.4,normal.x));
        color=glint*(.27+.54*key+.52*rim*rim+rgb.b*.57);
        color=mix(color,vec3(1.,.04,.115)*(.48+rgb.r),crimson);
        color=mix(color,vec3(.81,.95,1.)*1.72,ivory);
        // Balance the extra light from overlapping surfaces, especially
        // around the eyes and teeth, without dimming the free swarm.
        color*=mix(.046+.48*transparency,1.,smoothstep(-.11,.18,facing));
        color/=1.+transparency*(face.x<clip.z ? 1.1 : .52);
        if(face.x<clip.z) {
            radius=.89;
            color*=mix(.63,1.23,ivory);
            if(crimson>.1) color*=1.24;
        }
        if(id<.055) {
            float phase=TAU*u+time*1.37;
            p+=n*(.024+.22*v)+vec3(.065*cos(phase),.115*sin(phase),-.17*v);
            color=glint*(.18+.1*sin(phase));
        }
        order=clamp(.5-p.y*.39,0.,1.);
    } else {
        // Ground drifts backwards by the distance covered in two planted steps.
        float z=fract(v-stride*(3.28/5.6));
        p=vec3((u-.5)*5.,-1.304,5.6*(z-.5));
        float edge=smoothstep(.0,.28,min(z,1.-z))*(1.-smoothstep(.55,2.4,abs(p.x)));
        alpha=edge*(.24+.52*light);
        color=mix(vec3(.13,.36,.78),vec3(.62,.75,1.),light)*.58;
        order=.91;
    }
    p*=1.43;
    p.z-=.18;
    p*=bodyScale;
    float pointSize=pointScale;
    float gain=bodyBrightness*exposure;
    float t=time*.32+.75;
    float dust=smoothstep(.83,1.,id);
    float arrival=1.;
    if(assembly<1.) {
        vec3 start=freeSwarm(t,id,dust);
        p=orderedFlight(start,p,order,arrival);
    }
    vec4 view=modelViewMatrix*vec4(p,1.);
    // Keep the preview's perspective as the figure fits different viewports.
    view.z=mix(view.z,-7.+(view.z+7.)*7./(13.*bodyScale),arrival);
    gl_Position=projectionMatrix*view;
    float depth=clamp(distanceToCenter/-view.z,.45,1.8);
#ifdef DEPTH_PASS
    // Allow a thin layer of luminous points to overlap. Exclude the free
    // swirl, ambient motes and ground from the depth mask.
    if(id<.055 || id>=.93 || arrival<.97) gl_Position=vec4(2.,2.,2.,1.);
    else {
        float z=view.z-.135*distanceToCenter/13.;
        gl_Position.z=(projectionMatrix*vec4(view.xy,z,1.)).z*view.z/z;
    }
    gl_PointSize=max(2.,pointSize*6.*depth);
    return;
#endif
    tint=color*gain*(.29+.51*light)*depth;
    halo=1.+2.75*glow;
    opacity=mix(1.,alpha,arrival);
    float size=max(1.,pointSize*(1.12+.92*light)*depth*mix(1.,radius,arrival));
    blendFreeLight(p,arrival,depth,size);
#ifdef BEHIND_SURFACE
    opacity*=transparency;
#endif
    gl_PointSize=halo*size;
}
