# === Kuat DC：激活态 LED 灯条 / 火控锁定高亮 / 能源条呼吸着色器 ===
# 特性：按像素饱和度与亮度自动识别 LED 灯条、绯红锁角与翡翠能源条，实现温和呼吸 + 离子流光 + 悬停光刃
# 兼容：DirectX 11 / OpenGL，无需额外遮罩或辉光贴图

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
	float4 vPosition   : PDX_POSITION;
	float2 vTexCoord   : TEXCOORD0;
	float2 vLocalUV    : TEXCOORD1;
	float2 vScreenPos  : TEXCOORD2;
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

			float uSpan = abs( NextOffset.x - Offset.x );
			float localU = ( uSpan > 0.001f ) ? saturate( v.vTexCoord.x / uSpan ) : saturate( v.vTexCoord.x );
			Out.vLocalUV = float2( localU, saturate( v.vTexCoord.y ) );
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
	MainCode PixelShaderUp
		ConstantBuffers = { Common }
	[[
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			float4 OutColor = tex2D( MapTexture, v.vTexCoord );
			float maxC = max( OutColor.r, max( OutColor.g, OutColor.b ) );
			float minC = min( OutColor.r, min( OutColor.g, OutColor.b ) );
			float sat = maxC - minC;

			// 高饱和或高亮度彩色像素视为激活灯条/锁角/能量条区域
			float activeMask = saturate( smoothstep( 0.18f, 0.45f, sat ) * smoothstep( 0.25f, 0.55f, maxC ) + smoothstep( 0.72f, 0.92f, maxC ) );

			// 2.6 秒柔和呼吸脉冲 + 沿水平方向匀速流动的微弱离子波
			float breath = 0.5f + 0.5f * sin( Time * 2.4f );
			float iw = ( frac( v.vLocalUV.x * 1.15f - Time * 0.42f ) - 0.5f ) * 6.0f;
			float ionWave = exp( -iw * iw );

			OutColor.rgb += OutColor.rgb * ( breath * 0.26f + ionWave * 0.22f ) * activeMask * OutColor.a;

			OutColor *= Color;
			return OutColor;
		}
	]]

	MainCode PixelShaderOver
		ConstantBuffers = { Common }
	[[
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			float4 OutColor = tex2D( MapTexture, v.vTexCoord );
			float maxC = max( OutColor.r, max( OutColor.g, OutColor.b ) );
			float minC = min( OutColor.r, min( OutColor.g, OutColor.b ) );
			float sat = maxC - minC;
			float activeMask = saturate( smoothstep( 0.18f, 0.45f, sat ) * smoothstep( 0.25f, 0.55f, maxC ) + smoothstep( 0.65f, 0.90f, maxC ) );

			float dt = max( 0.0f, Time - AnimationTime );
			float sweepProgress = saturate( dt / 0.36f );
			float diagCoord = v.vLocalUV.x * 0.92f + v.vLocalUV.y * 0.18f;
			float sd = ( diagCoord - ( sweepProgress * 1.35f - 0.15f ) ) * 12.5f;
			float slashCore = exp( -sd * sd ) * ( 1.0f - sweepProgress * 0.85f );

			float breath = 0.5f + 0.5f * sin( Time * 3.2f );
			OutColor.rgb += OutColor.rgb * ( 0.22f + breath * 0.28f ) * activeMask * OutColor.a;
			OutColor.rgb += ( OutColor.rgb + float3( 0.22f, 0.20f, 0.16f ) ) * slashCore * 0.44f * OutColor.a;

			OutColor *= Color;
			return OutColor;
		}
	]]

	MainCode PixelShaderDown
		ConstantBuffers = { Common }
	[[
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			float4 OutColor = tex2D( MapTexture, v.vTexCoord );
			float dt = max( 0.0f, Time - AnimationTime );
			float clickFlash = exp( -dt * 18.0f );
			float pressDim = saturate( dt * 10.0f );

			OutColor.rgb *= ( 1.0f - 0.10f * pressDim );
			OutColor.rgb += ( OutColor.rgb + float3( 0.20f, 0.18f, 0.14f ) ) * clickFlash * 0.42f * OutColor.a;

			OutColor *= Color;
			return OutColor;
		}
	]]

	MainCode PixelShaderDisable
		ConstantBuffers = { Common }
	[[
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			float4 OutColor = tex2D( MapTexture, v.vTexCoord );
			OutColor.rgb = GreyOutLuminosity( OutColor.rgb, GREY_OUT_GREYNESS, GREY_OUT_BRIGHTNESS * 0.88f );
			float stripe = step( 0.72f, frac( ( v.vScreenPos.x * 95.0f + v.vScreenPos.y * 55.0f ) ) );
			OutColor.rgb *= ( 1.0f - stripe * 0.14f );
			OutColor *= Color;
			return OutColor;
		}
	]]

	MainCode PixelShaderText
		ConstantBuffers = { TextPixel }
	[[
		float4 main( VS_DEFAULT_TEXT_OUTPUT v ) : PDX_COLOR
		{
			float4 OutColor = DefaultTextPixelShader( v, MapTexture );

			#ifdef HOVERED
				OutColor.rgb = saturate( OutColor.rgb * 1.14f + float3( 0.05f, 0.04f, 0.03f ) );
			#endif

			#ifdef DISABLED
				OutColor.rgb = GreyOutLuminosity( OutColor.rgb, GREY_OUT_GREYNESS, GREY_OUT_BRIGHTNESS );
			#endif

			return OutColor;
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
	PixelShader = "PixelShaderUp"
}

Effect Down
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderDown"
}

Effect Disable
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderDisable"
}

Effect Over
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderOver"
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
	Defines = { "DISABLED" }
}

Effect TextOver
{
	VertexShader = "VertexShaderText"
	PixelShader = "PixelShaderText"
	Defines = { "HOVERED" }
}
