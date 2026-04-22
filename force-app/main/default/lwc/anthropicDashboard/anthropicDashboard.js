/**
 * anthropicDashboard.js
 *
 * Controlador del LWC que muestra el dashboard de consumo de Anthropic Claude.
 * El componente arranca vacío y carga los datos al presionar el botón Refresh.
 *
 * Estados posibles:
 *   - isEmpty:   estado inicial, sin datos cargados
 *   - isLoading: esperando respuesta del callout Apex
 *   - hasData:   datos cargados correctamente
 *   - hasError:  el callout falló o Apex lanzó una excepción
 */
import { LightningElement, track } from 'lwc';
import getRateLimitData from '@salesforce/apex/AnthropicDashboardController.getRateLimitData';

export default class AnthropicDashboard extends LightningElement {

    @track data = null;        // Resultado del callout Apex
    @track isLoading = false;  // true mientras espera la respuesta
    @track errorMessage = null; // Mensaje de error si el callout falla

    // ── Getters de estado ────────────────────────────────────────────────────

    /** Muestra los datos solo cuando el callout fue exitoso */
    get hasData() {
        return !this.isLoading && this.data !== null && this.data.success;
    }

    /** Muestra el error solo cuando no está cargando y hay un mensaje de error */
    get hasError() {
        return !this.isLoading && this.errorMessage !== null;
    }

    /** Estado inicial: sin datos y sin error */
    get isEmpty() {
        return !this.isLoading && this.data === null && !this.errorMessage;
    }

    /** Cantidad de modelos disponibles */
    get modelCount() {
        return this.data?.models?.length ?? 0;
    }

    // ── Getters de Requests ──────────────────────────────────────────────────

    /** Porcentaje de requests utilizados en el período actual */
    get requestsUsedPercent() {
        return this._calcPercent(this.data?.requestsLimit, this.data?.requestsRemaining);
    }

    /** Hora de reset del límite de requests formateada */
    get requestsResetFormatted() {
        return this._formatReset(this.data?.requestsReset);
    }

    // ── Getters de Input Tokens ──────────────────────────────────────────────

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

    // ── Getters de Output Tokens ─────────────────────────────────────────────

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

    // ── Handler ──────────────────────────────────────────────────────────────

    /**
     * Dispara el callout Apex al presionar Refresh.
     * Resetea el estado antes de cada llamada para limpiar datos previos.
     */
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

    // ── Helpers privados ─────────────────────────────────────────────────────

    /**
     * Calcula el porcentaje utilizado dado un límite y los restantes.
     * Devuelve 0 si los valores son inválidos.
     */
    _calcPercent(limit, remaining) {
        const l = parseInt(limit, 10);
        const r = parseInt(remaining, 10);
        if (!l || isNaN(l) || isNaN(r)) return 0;
        const used = l - r;
        return Math.min(100, Math.max(0, Math.round((used / l) * 100)));
    }

    /**
     * Formatea un número con separador de miles (locale es-AR).
     * Devuelve '—' si el valor es nulo o no es un número válido.
     */
    _formatNumber(value) {
        const n = parseInt(value, 10);
        if (isNaN(n)) return value ?? '—';
        return n.toLocaleString('es-AR');
    }

    /**
     * Formatea una fecha ISO 8601 como hora local (HH:mm:ss).
     * Devuelve '—' si el valor es nulo o no parseable.
     */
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
