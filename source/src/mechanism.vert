uniform float running, mechScale, mechSize, mechLight;
const float PI=TAU*.5;
vec2 polar(float a) { return vec2(cos(a),sin(a)); }
float band(float x,float width) { return 1.-smoothstep(0.,width,abs(x)); }
float rim(float v) { return band(min(v,1.-v),.11); }

#include <mechanism>

void main() {
    // All parts are represented even at minimum density.
    float id=(float(gl_VertexID%1000)+position.z)*.001;
    vec3 color=vec3(0.), p=vec3(0.);
    float order=0., alpha=1., radius=1.;
    if(assembly>0.) {
        p=mechanism(id,position.x,position.y,position.z,color,order,alpha,radius)*mechScale;
    }
    float arrival=1., t=time*.32+.75, dust=smoothstep(.83,1.,position.z);
    if(assembly<1.) p=orderedFlight(freeSwarm(t,position.z,dust),p,order,arrival);
    vec4 view=modelViewMatrix*vec4(p,1.);
    view.z=mix(view.z,-7.+(view.z+7.)*.32,arrival);
    gl_Position=projectionMatrix*view;
    float depth=clamp(7./-view.z,.45,1.8);
    float light=fract(position.z*251.73);
    // Thin rings and blade edges collect more light than the free swarm.
    vec3 attached=color*mechLight*pow(exposure,1.32)*(.28+.58*light)*depth;
    float size=max(1.,mechSize*radius*(1.12+.94*light)*depth);
    halo=1.+2.75*glow;
    opacity=alpha;
    if(arrival<1.) {
        float freeLight,freeSize;
        swarmLight(p,t,position.z,dust,depth,freeLight,freeSize);
        float blend=smoothstep(0.,.92,arrival);
        tint=mix(tint,attached,blend);
        halo=mix(1.+3.8*glow,halo,blend);
        size=mix(max(1.,freeSize*scale*depth),size,blend);
        opacity=mix(1.,opacity,blend);
    } else tint=attached;
    gl_PointSize=halo*size;
}
