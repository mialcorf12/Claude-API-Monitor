public with sharing class AnthropicDashboardController {

    private static final String NAMED_CREDENTIAL = 'callout:Anthropic_API';
    private static final String ANTHROPIC_VERSION = '2023-06-01';

    @AuraEnabled
    public static Map<String, Object> getRateLimitData() {
        Map<String, Object> result = new Map<String, Object>();

        try {
            // Llamada liviana a /v1/models — no consume tokens, devuelve rate limit headers
            HttpRequest req = new HttpRequest();
            req.setEndpoint(NAMED_CREDENTIAL + '/v1/models');
            req.setMethod('GET');
            req.setHeader('anthropic-version', ANTHROPIC_VERSION);
            req.setHeader('Content-Type', 'application/json');

            Http http = new Http();
            HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200) {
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

                // Lista de modelos disponibles
                Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                List<Object> modelList = (List<Object>) body.get('data');
                List<String> modelIds = new List<String>();
                for (Object m : modelList) {
                    Map<String, Object> modelMap = (Map<String, Object>) m;
                    modelIds.add((String) modelMap.get('id'));
                }
                result.put('models', modelIds);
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
