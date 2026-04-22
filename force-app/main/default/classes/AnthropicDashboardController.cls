/**
 * AnthropicDashboardController
 *
 * Controlador Apex para el LWC anthropicDashboard.
 * Realiza dos callouts a la API de Anthropic:
 *   1. POST /v1/messages  → obtiene los headers de rate limit en tiempo real
 *   2. GET  /v1/models    → obtiene la lista de modelos disponibles
 *
 * Autenticación: la API key se lee desde Custom Metadata (Anthropic_Config__mdt)
 * para evitar hardcodearla en el código.
 *
 * IMPORTANTE: No usar Named Credential con Password Auth — Salesforce interfiere
 * con el header x-api-key que requiere Anthropic.
 */
public with sharing class AnthropicDashboardController {

    private static final String ANTHROPIC_BASE_URL = 'https://api.anthropic.com/v1';
    private static final String ANTHROPIC_VERSION = '2023-06-01';

    /**
     * Obtiene el estado actual de rate limits y la lista de modelos disponibles.
     *
     * @return Map con las siguientes claves:
     *   - success (Boolean)
     *   - lastUpdated (String)
     *   - requestsLimit / requestsRemaining / requestsReset
     *   - inputTokensLimit / inputTokensRemaining / inputTokensReset
     *   - outputTokensLimit / outputTokensRemaining / outputTokensReset
     *   - tokensLimit / tokensRemaining / tokensReset
     *   - models (List<String>)
     *   - error (String) — solo si success = false
     */
    @AuraEnabled
    public static Map<String, Object> getRateLimitData() {
        Map<String, Object> result = new Map<String, Object>();

        try {
            // Leer API key desde Custom Metadata (Protected)
            Anthropic_Config__mdt config = Anthropic_Config__mdt.getInstance('Default');
            String apiKey = config.API_Key__c;

            // ── Callout 1: POST /v1/messages ─────────────────────────────────────
            // GET /v1/models no devuelve headers de rate limit.
            // El único endpoint que los garantiza es POST /v1/messages.
            // Usamos claude-haiku-4-5 con max_tokens=1 para minimizar costo (~$0.000025 USD).
            HttpRequest req = new HttpRequest();
            req.setEndpoint(ANTHROPIC_BASE_URL + '/messages');
            req.setMethod('POST');
            req.setHeader('x-api-key', apiKey);
            req.setHeader('anthropic-version', ANTHROPIC_VERSION);
            req.setHeader('Content-Type', 'application/json');
            req.setBody('{"model":"claude-haiku-4-5","max_tokens":1,"messages":[{"role":"user","content":"Hi"}]}');

            Http http = new Http();
            HttpResponse res = http.send(req);

            // 200 = respuesta normal
            // 529 = API sobrecargada — igual devuelve los headers de rate limit
            if (res.getStatusCode() == 200 || res.getStatusCode() == 529) {

                // Extraer headers de rate limit de la respuesta
                result.put('requestsLimit',     res.getHeader('anthropic-ratelimit-requests-limit'));
                result.put('requestsRemaining', res.getHeader('anthropic-ratelimit-requests-remaining'));
                result.put('requestsReset',     res.getHeader('anthropic-ratelimit-requests-reset'));

                result.put('inputTokensLimit',     res.getHeader('anthropic-ratelimit-input-tokens-limit'));
                result.put('inputTokensRemaining', res.getHeader('anthropic-ratelimit-input-tokens-remaining'));
                result.put('inputTokensReset',     res.getHeader('anthropic-ratelimit-input-tokens-reset'));

                result.put('outputTokensLimit',     res.getHeader('anthropic-ratelimit-output-tokens-limit'));
                result.put('outputTokensRemaining', res.getHeader('anthropic-ratelimit-output-tokens-remaining'));
                result.put('outputTokensReset',     res.getHeader('anthropic-ratelimit-output-tokens-reset'));

                // Total combinado (el más restrictivo entre input y output)
                result.put('tokensLimit',     res.getHeader('anthropic-ratelimit-tokens-limit'));
                result.put('tokensRemaining', res.getHeader('anthropic-ratelimit-tokens-remaining'));
                result.put('tokensReset',     res.getHeader('anthropic-ratelimit-tokens-reset'));

                // ── Callout 2: GET /v1/models ─────────────────────────────────────
                // Obtiene la lista de modelos disponibles para esta API key.
                HttpRequest modelsReq = new HttpRequest();
                modelsReq.setEndpoint(ANTHROPIC_BASE_URL + '/models');
                modelsReq.setMethod('GET');
                modelsReq.setHeader('x-api-key', apiKey);
                modelsReq.setHeader('anthropic-version', ANTHROPIC_VERSION);
                modelsReq.setHeader('Content-Type', 'application/json');

                HttpResponse modelsRes = http.send(modelsReq);
                if (modelsRes.getStatusCode() == 200) {
                    Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(modelsRes.getBody());
                    List<Object> modelList = (List<Object>) body.get('data');
                    List<String> modelIds = new List<String>();
                    for (Object m : modelList) {
                        Map<String, Object> modelMap = (Map<String, Object>) m;
                        modelIds.add((String) modelMap.get('id'));
                    }
                    result.put('models', modelIds);
                }

                result.put('success', true);
                result.put('lastUpdated', DateTime.now().format('dd/MM/yyyy HH:mm:ss'));

            } else {
                result.put('success', false);
                result.put('error', 'HTTP ' + res.getStatusCode() + ': ' + res.getBody());
            }

        } catch (Exception e) {
            result.put('success', false);
            result.put('error', e.getMessage());
        }

        return result;
    }
}
