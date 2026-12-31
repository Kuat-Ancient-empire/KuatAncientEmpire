# === Kuat DC：厄普西隆方尖碑实时谐振示波屏着色器 ===
# 特性：GPU 实时渲染 3 条不同频率、缓速相移干涉的翡翠与淡金动态正弦驻波 + 水平节点能量流
# 适用于：厄普西隆方尖碑中央谐振矩阵底板（728x195）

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
	MainCode PixelShaderObelisk
		ConstantBuffers = { Common }
	[[
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			float4 OutColor = tex2D( MapTexture, v.vTexCoord );
			float2 uv = v.vLocalUV;

			// 仅在矩阵内部有效区域绘制动态谐振驻波，四周柔和淡出不越过切角边框
			float innerX = smoothstep( 0.015f, 0.055f, uv.x ) * smoothstep( 0.015f, 0.055f, 1.0f - uv.x );
			float innerY = smoothstep( 0.05f, 0.14f, uv.y ) * smoothstep( 0.05f, 0.14f, 1.0f - uv.y );
			float innerMask = innerX * innerY;

			// 3 条实时相移谐振正弦波（主翡翠波、高频干涉波、淡金基准波）
			float y1 = 0.50f + 0.20f * sin( uv.x * 13.8f - Time * 1.45f ) * ( 0.85f + 0.15f * sin( Time * 0.7f ) );
			float y2 = 0.50f + 0.14f * sin( uv.x * 24.5f + Time * 2.10f + 1.2f );
			float y3 = 0.50f + 0.26f * sin( uv.x * 7.8f - Time * 0.75f + 2.4f );

			float d1 = ( uv.y - y1 ) * 52.0f;
			float d1h = ( uv.y - y1 ) * 16.0f;
			float d2 = ( uv.y - y2 ) * 60.0f;
			float d3 = ( uv.y - y3 ) * 46.0f;
			float w1 = exp( -d1 * d1 );
			float w1Halo = exp( -d1h * d1h ) * 0.22f;
			float w2 = exp( -d2 * d2 );
			float w3 = exp( -d3 * d3 );

			// 沿水平方向穿过的微弱扫描能量脉动
			float sn = ( frac( uv.x - Time * 0.22f ) - 0.5f ) * 10.0f;
			float scanNode = exp( -sn * sn );

			float3 emeraldCol = float3( 0.28f, 0.96f, 0.68f );
			float3 brightJade = float3( 0.62f, 1.00f, 0.84f );
			float3 paleGold   = float3( 0.90f, 0.78f, 0.48f );

			float3 waveGlow = emeraldCol * ( w1 * 0.58f + w1Halo ) + brightJade * ( w2 * 0.36f ) + paleGold * ( w3 * 0.32f );
			waveGlow *= ( 0.82f + 0.45f * scanNode );

			OutColor.rgb += waveGlow * innerMask * OutColor.a;

			// 顶部与底部亮翡翠边框微呼吸
			float maxC = max( OutColor.r, max( OutColor.g, OutColor.b ) );
			float rimMask = smoothstep( 0.42f, 0.75f, maxC ) * ( 1.0f - innerMask );
			float rimBreath = 0.5f + 0.5f * sin( Time * 2.0f );
			OutColor.rgb += OutColor.rgb * rimBreath * 0.22f * rimMask;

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
	PixelShader = "PixelShaderObelisk"
}

Effect Down
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderObelisk"
}

Effect Disable
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderObelisk"
}

Effect Over
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderObelisk"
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
