# === Kuat DC：九宫格与信息面板边框流光着色器 ===
# 特性：同时支持 corneredTileSpriteType（九宫格，Wrap 寻址）与普通面板；仅对高亮度细边框施加缓慢能量流光，内部文字区零闪烁
# 兼容：DirectX 11 / OpenGL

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
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
	}
}

VertexStruct VS_OUTPUT
{
	float4 vPosition  : PDX_POSITION;
	float2 vTexCoord  : TEXCOORD0;
	float2 vScreenPos : TEXCOORD1;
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
			Out.vScreenPos = Out.vPosition.xy;
			Out.vTexCoord = v.vTexCoord + Offset;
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
	MainCode PixelShaderPanel
		ConstantBuffers = { Common }
	[[
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			float4 OutColor = tex2D( MapTexture, v.vTexCoord );
			float maxC = max( OutColor.r, max( OutColor.g, OutColor.b ) );

			// 仅锁定细边框与角标等高亮结构像素（深炭/深海内部底板 maxC < 0.25 保持完全静止）
			float borderMask = smoothstep( 0.34f, 0.72f, maxC ) * step( 0.30f, OutColor.a );

			// 使用屏幕空间坐标驱动一道极平缓的对角光波滑过九宫格细边
			float wavePhase = frac( Time * 0.14f - ( v.vScreenPos.x * 0.42f - v.vScreenPos.y * 0.32f ) );
			float wd = ( wavePhase - 0.5f ) * 7.0f;
			float borderGlint = exp( -wd * wd );
			float subtleBreath = 0.5f + 0.5f * sin( Time * 1.4f );

			OutColor.rgb += ( OutColor.rgb + float3( 0.12f, 0.14f, 0.16f ) ) * ( borderGlint * 0.34f + subtleBreath * 0.08f ) * borderMask;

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
	PixelShader = "PixelShaderPanel"
}

Effect Down
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderPanel"
}

Effect Disable
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderPanel"
}

Effect Over
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderPanel"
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
