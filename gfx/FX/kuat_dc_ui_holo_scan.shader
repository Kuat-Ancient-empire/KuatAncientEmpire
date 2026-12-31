# === Kuat DC：星战全息视口实时扫描线与偶发信号微颤着色器 ===
# 特性：克制高清扫光带 + 屏幕空间稳定微扫线 + 每 6.8 秒一次持续 0.09 秒的轻微全息信号闪烁
# 适用于：全息蓝图 / 黑金危机 / 方尖碑 / 帝国档案馆的肖像扫描叠加层（自动继承贴图色调）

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
	float4 vPosition  : PDX_POSITION;
	float2 vTexCoord  : TEXCOORD0;
	float2 vLocalUV   : TEXCOORD1;
	float2 vScreenPos : TEXCOORD2;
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
	MainCode PixelShaderScan
		ConstantBuffers = { Common }
	[[
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			// 每 6.8 秒触发一次极短暂的水平全息信号微颤（不糊主体画面）
			float glitchCycle = frac( Time / 6.8f );
			float glitchWindow = step( 0.986f, glitchCycle );
			float bandHash = frac( sin( floor( v.vLocalUV.y * 26.0f ) * 127.1f + floor( Time * 28.0f ) * 311.7f ) * 43758.5453f );
			float glitchBand = step( 0.72f, bandHash ) * glitchWindow;

			float2 uv = v.vTexCoord;
			uv.x = saturate( uv.x + ( bandHash - 0.5f ) * 0.012f * glitchBand );
			float4 baseCol = tex2D( MapTexture, uv );

			// 主扫描光带从上向下匀速滑过（周期 7.5 秒），上下边界平滑淡出
			float scanPos = frac( Time * 0.133f );
			float scanDist = ( v.vLocalUV.y - scanPos ) * 14.0f;
			float scanBeam = exp( -scanDist * scanDist );
			float edgeFade = smoothstep( 0.0f, 0.08f, v.vLocalUV.y ) * smoothstep( 0.0f, 0.08f, 1.0f - v.vLocalUV.y );

			// 极细微水平全息网格波纹
			float microLine = 0.5f + 0.5f * sin( v.vLocalUV.y * 360.0f + Time * 2.2f );

			// 采样垂直相邻 4 行提取原扫线贴图主色调（每 3~4 行必命中实色扫描线，避免透明缝隙退回冰蓝）
			float4 s1 = tex2D( MapTexture, float2( 0.5f, 0.002f ) );
			float4 s2 = tex2D( MapTexture, float2( 0.5f, 0.005f ) );
			float4 s3 = tex2D( MapTexture, float2( 0.5f, 0.008f ) );
			float4 s4 = tex2D( MapTexture, float2( 0.5f, 0.011f ) );
			float3 tintRGB = s1.rgb * s1.a + s2.rgb * s2.a + s3.rgb * s3.a + s4.rgb * s4.a;
			float tintA = s1.a + s2.a + s3.a + s4.a;
			float3 tint = ( tintA > 0.005f ) ? ( tintRGB / tintA ) : float3( 0.45f, 0.85f, 1.0f );

			float beamAlpha = ( scanBeam * 0.14f + glitchBand * 0.12f ) * edgeFade;
			float finalAlpha = saturate( baseCol.a * ( 0.85f + microLine * 0.25f ) + beamAlpha );
			float3 finalRGB = lerp( baseCol.rgb, saturate( tint * 1.18f ), saturate( beamAlpha * 4.5f ) );

			float4 OutColor = float4( finalRGB, finalAlpha ) * Color;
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
	PixelShader = "PixelShaderScan"
}

Effect Down
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderScan"
}

Effect Disable
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderScan"
}

Effect Over
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderScan"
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
