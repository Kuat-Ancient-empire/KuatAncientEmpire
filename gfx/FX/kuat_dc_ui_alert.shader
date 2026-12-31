# === Kuat DC：危机协议顶部绯红扩散警报波着色器 ===
# 特性：由中央向左右两侧周期性扩散的绯红能量波纹 + 低频心跳呼吸，强化帝国优先通讯压迫感
# 适用于：黑金危机协议窗顶部警报条（1080p 与 1440p 双档位）

Includes = {
	"constants.fxh"
	"buttonstate.fxh"
	"text.fxh"
	"utils.fxh"
}

PixelShader =
{
	Samplers =
	{
		MapTexture =
		{
			Index = 0
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "None"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
	}
}

VertexStruct VS_OUTPUT
{
	float4 vPosition : PDX_POSITION;
	float2 vTexCoord : TEXCOORD0;
	float2 vLocalUV  : TEXCOORD1;
};

VertexShader =
{
	MainCode VertexShader
		ConstantBuffers = { Common }
	[[
		VS_OUTPUT main( const VS_INPUT v )
		{
			VS_OUTPUT Out;
			Out.vPosition = mul( WorldViewProjectionMatrix, float4( v.vPosition.xyz, 1.0f ) );
			Out.vTexCoord = v.vTexCoord + Offset;
			Out.vLocalUV = saturate( v.vTexCoord );
			return Out;
		}
	]]

	MainCode VertexShaderText
		ConstantBuffers = { TextVertex }
	[[
		VS_DEFAULT_TEXT_OUTPUT main( VS_DEFAULT_TEXT_INPUT v )
		{
			return DefaultTextVertexShader( v );
		}
	]]
}

PixelShader =
{
	MainCode PixelShaderAlert
		ConstantBuffers = { Common }
	[[
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			float4 OutColor = tex2D( MapTexture, v.vTexCoord );

			// 对称中心距离 [0..1]，生成由中央向左右两侧推进的绯红警戒波峰
			float distFromCenter = abs( v.vLocalUV.x - 0.5f ) * 2.0f;
			float waveFront = frac( Time * 0.55f );
			float wd = ( distFromCenter - waveFront ) * 6.5f;
			float outwardWave = exp( -wd * wd );
			// 波后拖尾柔光（衰减更快，强化向外扩散的方向感）
			float trailDist = saturate( waveFront - distFromCenter );
			float waveTrail = exp( -trailDist * 5.0f ) * step( distFromCenter, waveFront );
			float heartbeat = 0.5f + 0.5f * sin( Time * 2.8f );

			// 垂直柔和衰减，确保波光收束在警报条带内不产生硬边缘
			float vFade = smoothstep( 0.0f, 0.16f, v.vLocalUV.y ) * smoothstep( 0.0f, 0.16f, 1.0f - v.vLocalUV.y );
			// 上下装饰轨道与两侧 >>> <<< 警戒箭头获得更高波峰闪耀
			float chevronZone = smoothstep( 0.72f, 0.88f, distFromCenter );
			float boost = 0.38f + heartbeat * 0.32f + outwardWave * ( 0.85f + chevronZone * 0.45f ) + waveTrail * 0.25f;

			float3 crimsonWave = float3( 0.88f, 0.16f, 0.12f ) * outwardWave * vFade;
			float3 emberTrail = float3( 0.42f, 0.07f, 0.06f ) * waveTrail * vFade;
			float waveAddA = ( outwardWave * 0.26f + waveTrail * 0.10f ) * vFade;

			OutColor.rgb = saturate( OutColor.rgb * ( 0.80f + boost * 0.58f ) + crimsonWave * ( 0.48f + 0.52f * OutColor.a ) + emberTrail * 0.45f );
			OutColor.a = saturate( OutColor.a * ( 0.65f + heartbeat * 0.25f + outwardWave * 0.35f ) + waveAddA );

			OutColor *= Color;
			return OutColor;
		}
	]]

	MainCode PixelShaderText
		ConstantBuffers = { TextPixel }
	[[
		float4 main( VS_DEFAULT_TEXT_OUTPUT v ) : PDX_COLOR
		{
			return DefaultTextPixelShader( v, MapTexture );
		}
	]]
}

BlendState BlendState
{
	BlendEnable = yes
	SourceBlend = "src_alpha"
	DestBlend = "inv_src_alpha"
}

Effect Up
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderAlert"
}

Effect Down
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderAlert"
}

Effect Disable
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderAlert"
}

Effect Over
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderAlert"
}

Effect TextUp
{
	VertexShader = "VertexShaderText"
	PixelShader = "PixelShaderText"
}

Effect TextDown
{
	VertexShader = "VertexShaderText"
	PixelShader = "PixelShaderText"
}

Effect TextDisable
{
	VertexShader = "VertexShaderText"
	PixelShader = "PixelShaderText"
}

Effect TextOver
{
	VertexShader = "VertexShaderText"
	PixelShader = "PixelShaderText"
}
