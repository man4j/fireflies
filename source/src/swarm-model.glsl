attribute vec2 anchor;
uniform float bodyScale, bodyBrightness, pointScale;

// Blend the model's lighting into the same free swarm used between scenes.
void blendFreeLight(vec3 p,float arrival,float depth,inout float size) {
    if(arrival>=1.) return;
    vec3 attached=tint;
    float freeLight,freeSize;
    swarmLight(p,time*.32+.75,position.z,smoothstep(.83,1.,position.z),depth,freeLight,freeSize);
    float blend=smoothstep(0.,.95,arrival);
    tint=mix(tint,attached,blend);
    halo=mix(1.+3.8*glow,halo,blend);
    size=mix(max(1.,freeSize*scale*depth),size,blend);
}
