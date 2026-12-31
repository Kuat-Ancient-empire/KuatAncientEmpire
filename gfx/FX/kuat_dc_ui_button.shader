# === Kuat DC：全系列交互按钮通用手感着色器 ===
# 特性：悬停瞬间（Time - AnimationTime）斜切光刃横扫 + 边缘缓速流光 + 按下实体阻尼脉冲 + 禁用暗斜纹网格
# 兼容：DirectX 11 / OpenGL，支持 1 帧与多帧按钮及文字四态渲染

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

			// 将单帧或多帧水平条带 UV 统一归一化到 [0, 1]，兼容九宫格（NextOffset == Offset）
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

			// 常态下仅对亮色切角边框与微标施加极柔和的慢速流光，不影响正文阅读
			float rimMask = smoothstep( 0.34f, 0.72f, maxC ) * OutColor.a;
			float sweepPhase = frac( Time * 0.16f - v.vLocalUV.x * 0.85f - v.vLocalUV.y * 0.25f );
			float sd = ( sweepPhase - 0.5f ) * 7.5f;
			float ambientRim = exp( -sd * sd ) * 0.14f;
			OutColor.rgb += OutColor.rgb * ambientRim * rimMask;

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
			float rimMask = smoothstep( 0.30f, 0.68f, maxC );

			// 悬停瞬间（0.0 ~ 0.38s）触发一道由左向右的斜切高光刃扫掠
			float dt = max( 0.0f, Time - AnimationTime );
			float sweepProgress = saturate( dt / 0.38f );
			float diagCoord = v.vLocalUV.x * 0.92f + v.vLocalUV.y * 0.18f;
			float slashDist = ( diagCoord - ( sweepProgress * 1.35f - 0.15f ) ) * 13.0f;
			float slashCore = exp( -slashDist * slashDist ) * ( 1.0f - sweepProgress * 0.85f );

			// 稳态悬停：沿边框游走细微光斑 + 边框整体提亮
			float hoverEase = saturate( dt * 5.0f );
			float bf = ( frac( Time * 0.36f - v.vLocalUV.x ) - 0.5f ) * 6.5f;
			float borderFlow = exp( -bf * bf );
			float3 accentTint = lerp( float3( 0.88f, 0.95f, 1.0f ), OutColor.rgb + float3( 0.22f, 0.22f, 0.22f ), 0.65f );

			OutColor.rgb += accentTint * ( slashCore * 0.42f + ( 0.14f + borderFlow * 0.28f ) * rimMask * hoverEase ) * OutColor.a;
			OutColor.rgb += OutColor.rgb * 0.08f * hoverEase;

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
			float maxC = max( OutColor.r, max( OutColor.g, OutColor.b ) );
			float rimMask = smoothstep( 0.30f, 0.68f, maxC );

			// 按下瞬间（0.0 ~ 0.14s）触发瞬时收束闪光随后微沉，提供实体按键阻尼感
			float dt = max( 0.0f, Time - AnimationTime );
			float clickFlash = exp( -dt * 18.0f );
			float pressDim = saturate( dt * 10.0f );

			OutColor.rgb *= ( 1.0f - 0.12f * pressDim );
			OutColor.rgb += ( OutColor.rgb + float3( 0.18f, 0.16f, 0.12f ) ) * ( clickFlash * 0.36f + rimMask * 0.16f ) * OutColor.a;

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

			// 叠加极细 45 度暗斜纹禁行网格，区分不可交互状态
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
				OutColor.rgb = saturate( OutColor.rgb * 1.12f + float3( 0.04f, 0.04f, 0.03f ) );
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
