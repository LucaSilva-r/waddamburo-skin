// Drumhead menu light (Entry & Song Select), drawn on one additive overlay clip ("atmos") above the backgrounds:
//   - a soft glow on the drum that breathes with the bass
//   - two slowly drifting ambient washes (mid / high)
//   - a faint radial spectrum halo around the drum
// It never reads the background texture: the clips below draw with the default shader, and a crossfade between
// song backgrounds still costs one pass of this effect.
//
// u_skin_param0: (accentR, accentG, accentB, intensity)
// u_skin_param1: (centerX, centerY, washX, washY) in 0..1 stage coordinates: the script moves the first wash once a
//                frame (the second is its mirror), so no pixel pays for sin/cos. Cheap enough for phones' GPUs.
// u_skin_audio:  (bass, mid, high, energy), smoothed on the CPU once per tick

float4 effect(float2 uv, float4 colorMul, float4 colorAdd) {
    float3 accent   = u_skin_param0.rgb;
    float intensity = u_skin_param0.a * colorMul.a;
    float2 center   = u_skin_param1.xy;
    float bass = u_skin_audio.x;
    float mid  = u_skin_audio.y;
    float high = u_skin_audio.z;

    // Aspect-corrected coordinates relative to the drum center.
    float aspect = u_skin_time.z / max(u_skin_time.w, 1.0);
    float2 d = uv - center;
    d.x *= aspect;
    float dist = length(d);

    // 1. Central drum ambient glow.
    float centerGlow = exp(-dist * dist * 4.5) * (0.06 + 0.16 * bass);

    // 2. Two slowly drifting soft ambient light washes (the second mirrors the first across the screen).
    float2 p0 = u_skin_param1.zw;
    float2 p1 = float2(1.0, 0.96) - p0;
    float2 d0 = (uv - p0) * float2(aspect, 1.0);
    float2 d1 = (uv - p1) * float2(aspect, 1.0);
    float wash0 = exp(-dot(d0, d0) * 3.2) * (0.03 + 0.13 * mid);
    float wash1 = exp(-dot(d1, d1) * 3.4) * (0.02 + 0.11 * high);

    // 3. Faint radial spectrum halo around the drum: the only texture fetch, skipped away from the ring. Its angle
    //    (0 right, 1 left, mirrored top/bottom) from the direction's x alone: no atan2.
    float ring = (dist - 0.30) * 5.5;
    float halo = 0.0;
    if (abs(ring) < 3.0) {
        float angNorm = 0.5 - 0.5 * d.x / max(dist, 1e-4);
        halo = exp(-ring * ring) * sampleAudioSpectrum(angNorm * 0.85 + 0.04) * 0.10;
    }

    float3 warmAccent = lerp(accent, float3(1.0, 0.92, 0.85), 0.25);
    float3 coolAccent = lerp(accent, float3(0.55, 0.68, 0.96), 0.55);
    float3 glow = (accent * (centerGlow + halo) + warmAccent * wash0 + coolAccent * wash1) * intensity;

    // Interleaved gradient noise (as fs_quad does): +-half a step, so the soft gradients don't band in 8 bits.
    float2 pixel = floor(uv * u_skin_time.zw);
    float noise = frac(52.9829189 * frac(dot(pixel, float2(0.06711056, 0.00583715))));
    glow = max(glow + (noise - 0.5) / 255.0, 0.0);

    // Added onto what is below (the clip blends "add"): colour only.
    return float4(glow, 0.0);
}
