# === Kuat DC：磷光余晖雷达与双环反向准星着色器 ===
# 特性：极坐标真实余晖扫描（前端锐亮、尾迹指数衰减）+ 内外双环反向流光 + 中心微脉冲
# 适用于：黑金星图刻度环 / 全息双环火控准星 / 火控雷达 / 方尖碑六芒印记 / 档案馆星盘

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
	MainCode PixelShaderRadar
		ConstantBuffers = { Common }
	[[
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			float4 baseCol = tex2D( MapTexture, v.vTexCoord );
			float2 p = v.vLocalUV - float2( 0.5f, 0.5f );
			float r = length( p );

			// 极坐标角度归一化到 [0, 1]
			float angleNorm = frac( ( atan2( p.y, p.x ) + 3.14159265f ) / 6.2831853f );

			// 沿正上方径向 6 个固定探针点自动提取贴图主题色（缓存友好，零配置适配黑金/火控/冰蓝/翡翠/香槟金）
			float4 p0 = tex2D( MapTexture, float2( 0.50f, 0.08f ) );
			float4 p1 = tex2D( MapTexture, float2( 0.50f, 0.11f ) );
			float4 p2 = tex2D( MapTexture, float2( 0.50f, 0.14f ) );
			float4 p3 = tex2D( MapTexture, float2( 0.50f, 0.17f ) );
			float4 p4 = tex2D( MapTexture, float2( 0.50f, 0.20f ) );
			float4 p5 = tex2D( MapTexture, float2( 0.50f, 0.24f ) );
			float3 accRGB = p0.rgb * p0.a + p1.rgb * p1.a + p2.rgb * p2.a + p3.rgb * p3.a + p4.rgb * p4.a + p5.rgb * p5.a;
			float accA = p0.a + p1.a + p2.a + p3.a + p4.a + p5.a;
			float3 themeTint = ( accA > 0.01f ) ? ( accRGB / accA ) : float3( 0.72f, 0.85f, 0.96f );
			float3 brightTint = saturate( lerp( themeTint, float3( 1.0f, 1.0f, 1.0f ), 0.22f ) );

			// 外圈主扫描指针（顺时针匀速旋转，前端锐亮 + 磷光指数拖尾余晖）
			float cwHead = frac( Time * 0.15f );
			float cwTrailDist = frac( cwHead - angleNorm );
			float cwBeam = exp( -cwTrailDist * 5.2f );
			float cwEdge = exp( -cwTrailDist * 48.0f );

			// 内圈反向副环双叶扫掠（逆时针慢速运转）
			float ccwPhase = frac( angleNorm * 2.0f + Time * 0.18f );
			float ccwD = ( ccwPhase - 0.5f ) * 4.5f;
			float ccwGlow = exp( -ccwD * ccwD );

			// 区域权重：圆盘内透明磷光扇面严格约束在最小外环之内（r <= 0.415），避免任何方框溢出
			float outerZone = smoothstep( 0.22f, 0.34f, r ) * smoothstep( 0.50f, 0.44f, r );
			float innerZone = smoothstep( 0.35f, 0.20f, r ) * smoothstep( 0.04f, 0.10f, r );
			float discMask = smoothstep( 0.415f, 0.365f, r ) * smoothstep( 0.03f, 0.08f, r );
			float ringPulse = smoothstep( 0.04f, 0.00f, abs( r - 0.385f ) );

			// 1) 原始线框扫掠提亮（常态微沉，扫描锋面经过时显著点亮金属/全息光泽）
			float lineBoost = ( cwBeam * 1.15f + cwEdge * 1.85f ) * ( 0.55f + 0.45f * outerZone ) + ccwGlow * 0.90f * innerZone;
			float3 lineRGB = saturate( baseCol.rgb * ( 0.92f + lineBoost ) + brightTint * ( cwEdge * 0.55f + cwBeam * 0.18f ) );
			float lineAlpha = saturate( baseCol.a * ( 0.80f + cwBeam * 0.48f + cwEdge * 0.55f + ccwGlow * 0.28f * innerZone ) );

			// 2) 圆盘内部克制半透明极坐标磷光扇面 + 锐利扫描锋线
			float sectorAlpha = ( cwBeam * 0.11f + cwEdge * 0.24f + ringPulse * cwBeam * 0.08f ) * discMask;
			float3 sectorRGB = lerp( themeTint * 0.95f, brightTint * 1.15f, saturate( cwEdge * 1.2f ) );

			// 将线框层柔和叠于扇面之上，避免透明区黑底吃掉扇面色相
			float outAlpha = saturate( lineAlpha + sectorAlpha * ( 1.0f - lineAlpha ) );
			float lineWeight = ( outAlpha > 0.001f ) ? saturate( lineAlpha / outAlpha ) : 0.0f;
			float3 finalRGB = lerp( sectorRGB, lineRGB, lineWeight );

			float4 OutColor = float4( saturate( finalRGB ), outAlpha ) * Color;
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
	PixelShader = "PixelShaderRadar"
}

Effect Down
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderRadar"
}

Effect Disable
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderRadar"
}

Effect Over
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderRadar"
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
