#pragma pack_matrix(column_major)
#ifdef SLANG_HLSL_ENABLE_NVAPI
#include "nvHLSLExtns.h"
#endif

#ifndef __DXC_VERSION_MAJOR
// warning X3557: loop doesn't seem to do anything, forcing loop to unroll
#pragma warning(disable : 3557)
#endif

struct SLANG_ParameterGroup_SkinUniforms_0
{
    float4 u_skin_time_0;
    float4 u_skin_param0_0;
    float4 u_skin_param1_0;
    float4 u_skin_uv_rect_0;
    float4 u_skin_audio_0;
};

cbuffer SkinUniforms_0 : register(b0)
{
    SLANG_ParameterGroup_SkinUniforms_0 SkinUniforms_0;
}
Texture2D<float4 > s_audioTexture_0 : register(t1);

SamplerState s_audioSampler_0 : register(s1);

float sampleAudioSpectrum_0(float freq_0)
{
    return s_audioTexture_0.Sample(s_audioSampler_0, float2(clamp(freq_0, 0.0f, 1.0f), 0.25f)).x;
}

float4 effect_0(float2 uv_0, float4 colorMul_0, float4 colorAdd_0)
{
    float3 accent_0 = SkinUniforms_0.u_skin_param0_0.xyz;
    float intensity_0 = SkinUniforms_0.u_skin_param0_0.w * colorMul_0.w;
    float bass_0 = SkinUniforms_0.u_skin_audio_0.x;
    float mid_0 = SkinUniforms_0.u_skin_audio_0.y;
    float high_0 = SkinUniforms_0.u_skin_audio_0.z;
    float aspect_0 = SkinUniforms_0.u_skin_time_0.z / max(SkinUniforms_0.u_skin_time_0.w, 1.0f);
    float2 d_0 = uv_0 - SkinUniforms_0.u_skin_param1_0.xy;
    d_0[int(0)] = d_0[int(0)] * aspect_0;
    float dist_0 = length(d_0);
    float centerGlow_0 = exp(- dist_0 * dist_0 * 4.5f) * (0.059999998658895493f + 0.15999999642372131f * bass_0);
    float2 p0_0 = SkinUniforms_0.u_skin_param1_0.zw;
    float2 _S1 = float2(aspect_0, 1.0f);
    float2 d0_0 = (uv_0 - p0_0) * _S1;
    float2 d1_0 = (uv_0 - (float2(1.0f, 0.95999997854232788f) - p0_0)) * _S1;
    float wash0_0 = exp(- dot(d0_0, d0_0) * 3.2000000476837158f) * (0.029999999329447746f + 0.12999999523162842f * mid_0);
    float wash1_0 = exp(- dot(d1_0, d1_0) * 3.4000000953674316f) * (0.019999999552965164f + 0.10999999940395355f * high_0);
    float ring_0 = (dist_0 - 0.30000001192092896f) * 5.5f;
    float halo_0;
    if((abs(ring_0)) < 3.0f)
    {
        halo_0 = exp(- ring_0 * ring_0) * sampleAudioSpectrum_0((0.5f - 0.5f * d_0.x / max(dist_0, 9.9999997473787516e-05f)) * 0.85000002384185791f + 0.039999999105930328f) * 0.10000000149011612f;
    }
    else
    {
        halo_0 = 0.0f;
    }
    return float4(max((accent_0 * (centerGlow_0 + halo_0) + lerp(accent_0, float3(1.0f, 0.92000001668930054f, 0.85000002384185791f), (float3)0.25f) * wash0_0 + lerp(accent_0, float3(0.55000001192092896f, 0.68000000715255737f, 0.95999997854232788f), (float3)0.55000001192092896f) * wash1_0) * intensity_0 + (frac(52.982917785644531f * frac(dot(floor(uv_0 * SkinUniforms_0.u_skin_time_0.zw), float2(0.067110560834407806f, 0.0058371499180793762f)))) - 0.5f) / 255.0f, (float3)0.0f), 0.0f);
}

struct VsOut_0
{
    float4 v_color0_0 : COLOR0;
    float4 v_color1_0 : COLOR1;
    float2 v_texcoord0_0 : TEXCOORD0;
};

float4 main(VsOut_0 input_0) : SV_TARGET
{
    if((SkinUniforms_0.u_skin_time_0.y) < -1.0f)
    {
        return SkinUniforms_0.u_skin_param0_0 + SkinUniforms_0.u_skin_param1_0 + SkinUniforms_0.u_skin_uv_rect_0 + SkinUniforms_0.u_skin_audio_0;
    }
    return effect_0(input_0.v_texcoord0_0, input_0.v_color0_0, input_0.v_color1_0);
}

