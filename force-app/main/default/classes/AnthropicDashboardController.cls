public with sharing class AnthropicDashboardController {

    private static final String ANTHROPIC_BASE_URL = 'https://api.anthropic.com/v1';
    private static final String ANTHROPIC_VERSION = '2023-06-01';

    @AuraEnabled
    public static Map<String, Object> getRateLimitData() {
        Map<String, Object> result = new Map<String, Object>();

        try {
            Anthropic_Config__mdt config = Anthropic_Config__mdt.getInstance('Default');
            String apiKey = config.API_Key__c;

            // POST /v1/messages con el mensaje más liviano posible
            // Es el único endpoint que garantiza devolver los headers de rate limit
            HttpRequest req = new HttpRequest();
            req.setEndpoint(ANTHROPIC_BASE_URL + '/messages');
            req.setMethod('POST');
            req.setHeader('x-api-key', apiKey);
            req.setHeader('anthropic-version', ANTHROPIC_VERSION);
            req.setHeader('Content-Type', 'application/json');
            req.setBody('{"model":"claude-haiku-4-5","max_tokens":1,"messages":[{"role":"user","content":"Hi"}]}');

            Http http = new Http();
            HttpResponse res = http.send(req);

            // 200 = respuesta normal, 529 = sobrecargado — ambos devuelven rate limit headers
            if (res.getStatusCode() == 200 || res.getStatusCode() == 529) {

                // Rate limit headers
                result.put('requestsLimit',     res.getHeader('anthropic-ratelimit-requests-limit'));
                result.put('requestsRemaining', res.getHeader('anthropic-ratelimit-requests-remaining'));
                result.put('requestsReset',     res.getHeader('anthropic-ratelimit-requests-reset'));

                result.put('inputTokensLimit',     res.getHeader('anthropic-ratelimit-input-tokens-limit'));
                result.put('inputTokensRemaining', res.getHeader('anthropic-ratelimit-input-tokens-remaining'));
                result.put('inputTokensReset',     res.getHeader('anthropic-ratelimit-input-tokens-reset'));

                result.put('outputTokensLimit',     res.getHeader('anthropic-ratelimit-output-tokens-limit'));
                result.put('outputTokensRemaining', res.getHeader('anthropic-ratelimit-output-tokens-remaining'));
                result.put('outputTokensReset',     res.getHeader('anthropic-ratelimit-output-tokens-reset'));

                result.put('tokensLimit',     res.getHeader('anthropic-ratelimit-tokens-limit'));
                result.put('tokensRemaining', res.getHeader('anthropic-ratelimit-tokens-remaining'));
                result.put('tokensReset',     res.getHeader('anthropic-ratelimit-tokens-reset'));

                // Modelos — llamada separada a /v1/models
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
