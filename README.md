# Claude API Monitor

Salesforce LWC dashboard para monitorear en tiempo real el consumo y rate limits de tu cuenta Anthropic Claude.

## ¿Qué muestra?

| Métrica | Descripción |
|---|---|
| Requests por minuto | Límite, restantes y hora de reset |
| Input tokens por minuto | Límite, restantes y hora de reset |
| Output tokens por minuto | Límite, restantes y hora de reset |
| Modelos disponibles | Lista de modelos activos en tu cuenta |

> Los datos se actualizan al presionar el botón **Refresh**. Cada refresh consume ~10 input tokens + 1 output token (claude-haiku-4-5).

## Arquitectura

```
LWC (anthropicDashboard)
    └── Apex (AnthropicDashboardController)
            ├── POST /v1/messages  →  rate limit headers
            └── GET  /v1/models    →  lista de modelos
```

La autenticación se realiza via **Custom Metadata** (`Anthropic_Config__mdt`) — la API key nunca vive en el código.

## Prerrequisitos

- Salesforce org (cualquier edición que soporte LWC)
- API key de Anthropic (`sk-ant-...`)
- Salesforce CLI (`sf`) instalado

## Setup

### 1. Remote Site Setting

`Setup → Security → Remote Site Settings → New`

| Campo | Valor |
|---|---|
| Name | `Anthropic_API` |
| Remote Site URL | `https://api.anthropic.com` |
| Active | ✅ |

### 2. Custom Metadata

`Setup → Custom Metadata Types → New`

| Campo | Valor |
|---|---|
| Label | `Anthropic Config` |
| Object Name | `Anthropic_Config` |

Agregar campo:

| Campo | Valor |
|---|---|
| Type | `Text` |
| Field Name | `API_Key` |
| Length | `200` |
| Protected | ✅ |

Agregar registro: `Manage Records → New`

| Campo | Valor |
|---|---|
| Label | `Default` |
| Name | `Default` |
| API Key | `sk-ant-...` |

### 3. Deploy

```bash
# Autenticarse en la org
sf org login web --alias mi-org

# Deployar
sf project deploy start --source-dir force-app --target-org mi-org
```

### 4. Agregar a una página

`Setup → App Builder` → abrí o creá una App Page → arrastrá el componente `anthropicDashboard` desde el panel izquierdo → **Save → Activate**.

## Estructura del proyecto

```
force-app/main/default/
├── classes/
│   ├── AnthropicDashboardController.cls        # Apex: callouts a Anthropic API
│   └── AnthropicDashboardController.cls-meta.xml
└── lwc/
    └── anthropicDashboard/
        ├── anthropicDashboard.html              # Template del dashboard
        ├── anthropicDashboard.js                # Lógica del componente
        ├── anthropicDashboard.css               # Estilos (SLDS + custom)
        └── anthropicDashboard.js-meta.xml       # Metadata del componente
```

## Decisiones de diseño

### ¿Por qué POST /v1/messages y no GET /v1/models?

`GET /v1/models` no devuelve headers de rate limit. El único endpoint que los garantiza es `POST /v1/messages`. Se usa el modelo más barato (`claude-haiku-4-5`) con `max_tokens: 1` para minimizar el costo por refresh.

### ¿Por qué Custom Metadata y no Named Credential?

El Named Credential con Password Authentication de Salesforce interfiere con headers custom como `x-api-key`. La solución más simple y segura es guardar la API key en Custom Metadata (Protected) e inyectarla manualmente en el header del callout.

## Limitaciones

- **Sin datos históricos**: Anthropic no expone métricas de facturación/gasto acumulado en su API pública. Eso requiere Admin API key, disponible solo para cuentas con organización.
- **Rate limits en tiempo real**: los valores reflejan el estado del rate limit en el momento del refresh, no promedios históricos.
- **Costo por refresh**: ~$0.000025 USD por cada vez que se presiona Refresh (1 llamada a claude-haiku-4-5 con 1 token).
