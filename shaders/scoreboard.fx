float gTime;
float gStartTime;
float gDuration;
float2 gRes;
float2 gSize;

texture gTexture;

sampler Sampler0 = sampler_state
{
    Texture = <gTexture>;
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};

struct VSInput
{
    float3 Position : POSITION;
    float4 Diffuse : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position : POSITION;
    float4 Diffuse : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

PSInput VS_Main(VSInput VS)
{
    PSInput PS = (PSInput)0;

    float progress = (gTime - gStartTime) / gDuration;
    progress = saturate(progress);

    // Easing OutBounce para efecto de gravedad/caida
    float c1 = 1.70158;
    float c3 = c1 + 1;
    float eased = 1 + c3 * pow(progress - 1, 3) + c1 * pow(progress - 1, 2);
    
    // Rotamos de -90 grados (arriba/atrás) a 0 grados (frente)
    float angle = radians(-90.0 * (1.0 - eased));

    // COORDENADAS LOCALES
    // Pivote X: Centro (0.0)
    // Pivote Y: Arriba (0.0). La parte de abajo es gSize.y
    
    float2 localPos;
    localPos.x = (VS.TexCoord.x - 0.5) * gSize.x; 
    localPos.y = VS.TexCoord.y * gSize.y; // 0 arriba, Height abajo

    // ROTACIÓN 3D
    float cosA = cos(angle);
    float sinA = sin(angle);

    float3 pos;
    pos.x = localPos.x;
    
    // Rotación standard eje X
    // Como el pivote Y es 0, la parte superior no se mueve, solo la inferior
    pos.y = localPos.y * cosA;
    pos.z = localPos.y * sinA;

    // PERSPECTIVA
    // Ajustamos FOV. Entre más alto el divisor, más exagerado el 3D.
    // Usamos 1000.0 como distancia focal promedio.
    float fov = 1000.0; 
    float perspective = 1.0 + (pos.z / fov);

    // Aplicar perspectiva a X e Y
    pos.x /= perspective;
    pos.y /= perspective;

    // RECONSTRUCCIÓN DE PANTALLA
    // Recuperamos la posición donde se debe dibujar.
    // VS.Position.xy es la esquina top-left del quad original + offset actual
    
    // Centro X original en pantalla
    float screenCenterX = VS.Position.x + (gSize.x * 0.5 - (VS.TexCoord.x * gSize.x));
    // Top Y original en pantalla
    float screenTopY = VS.Position.y - (VS.TexCoord.y * gSize.y);

    float2 finalScreenPos;
    finalScreenPos.x = screenCenterX + pos.x;
    finalScreenPos.y = screenTopY + pos.y;

    // CLIP SPACE
    PS.Position.x = (finalScreenPos.x / gRes.x) * 2.0 - 1.0;
    PS.Position.y = -((finalScreenPos.y / gRes.y) * 2.0 - 1.0);
    PS.Position.z = 0.5;
    PS.Position.w = 1.0;

    PS.Diffuse = VS.Diffuse;
    PS.TexCoord = VS.TexCoord;

    return PS;
}

float4 PS_Main(PSInput PS) : COLOR0
{
    return tex2D(Sampler0, PS.TexCoord) * PS.Diffuse;
}

technique swingTop
{
    pass P0
    {
        VertexShader = compile vs_2_0 VS_Main();
        PixelShader = compile ps_2_0 PS_Main();
        CullMode = None;
        ZEnable = False;
    }
}