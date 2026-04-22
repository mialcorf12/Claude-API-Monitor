import { LightningElement, track } from 'lwc';
import getRateLimitData from '@salesforce/apex/AnthropicDashboardController.getRateLimitData';

export default class AnthropicDashboard extends LightningElement {

    @track data = null;
    @track isLoading = false;
    @track errorMessage = null;

    get hasData() {
        return !this.isLoading && this.data !== null && this.data.success;
    }

    get hasError() {
        return !this.isLoading && this.errorMessage !== null;
    }

    get isEmpty() {
        return !this.isLoading && this.data === null && !this.errorMessage;
    }

    get modelCount() {
        return this.data?.models?.length ?? 0;
    }

    // --- Requests ---
    get requestsUsedPercent() {
        return this._calcPercent(this.data?.requestsLimit, this.data?.requestsRemaining);
    }

    get requestsResetFormatted() {
        return this._formatReset(this.data?.requestsReset);
    }

    // --- Input Tokens ---
    get inputTokensLimitFormatted() {
        return this._formatNumber(this.data?.inputTokensLimit);
    }

    get inputTokensRemainingFormatted() {
        return this._formatNumber(this.data?.inputTokensRemaining);
    }

    get inputTokensUsedPercent() {
        return this._calcPercent(this.data?.inputTokensLimit, this.data?.inputTokensRemaining);
    }

    get inputTokensResetFormatted() {
        return this._formatReset(this.data?.inputTokensReset);
    }

    // --- Output Tokens ---
    get outputTokensLimitFormatted() {
        return this._formatNumber(this.data?.outputTokensLimit);
    }

    get outputTokensRemainingFormatted() {
        return this._formatNumber(this.data?.outputTokensRemaining);
    }

    get outputTokensUsedPercent() {
        return this._calcPercent(this.data?.outputTokensLimit, this.data?.outputTokensRemaining);
    }

    get outputTokensResetFormatted() {
        return this._formatReset(this.data?.outputTokensReset);
    }

    // --- Handlers ---
    handleRefresh() {
        this.isLoading = true;
        this.errorMessage = null;
        this.data = null;

        getRateLimitData()
            .then(result => {
                if (result.success) {
                    this.data = result;
                } else {
                    this.errorMessage = result.error;
                }
            })
            .catch(error => {
                this.errorMessage = error?.body?.message ?? 'Error inesperado al llamar a Apex.';
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    // --- Helpers ---
    _calcPercent(limit, remaining) {
        const l = parseInt(limit, 10);
        const r = parseInt(remaining, 10);
        if (!l || isNaN(l) || isNaN(r)) return 0;
        const used = l - r;
        return Math.min(100, Math.max(0, Math.round((used / l) * 100)));
    }

    _formatNumber(value) {
        const n = parseInt(value, 10);
        if (isNaN(n)) return value ?? '—';
        return n.toLocaleString('es-AR');
    }

    _formatReset(isoString) {
        if (!isoString) return '—';
        try {
            return new Date(isoString).toLocaleTimeString('es-AR', {
                hour: '2-digit',
                minute: '2-digit',
                second: '2-digit'
            });
        } catch {
            return isoString;
        }
    }
}
