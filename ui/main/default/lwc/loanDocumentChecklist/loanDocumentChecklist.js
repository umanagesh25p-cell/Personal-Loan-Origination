import { LightningElement, api, wire } from 'lwc';
import getChecks from '@salesforce/apex/LoanChecklistController.getChecks';
import verifyCheck from '@salesforce/apex/LoanChecklistController.verifyCheck';
import { refreshApex } from '@salesforce/apex';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class LoanDocumentChecklist extends LightningElement {
    @api recordId;
    checks = [];
    loading = true;
    busy = false;
    error = '';
    result;

    @wire(getChecks, { applicationId: '$recordId' })
    load(result) {
        this.result = result;
        const { data, error } = result;
        if (data === undefined && !error) return;
        this.loading = false;
        this.checks = data || [];
        this.error = error ? this.message(error) : '';
    }
    get hasRows() { return this.checks.length > 0; }
    get remaining() { return this.checks.filter(row => !row.Verified__c).length; }
    message(e) { return e?.body?.message || e?.message || 'Check your access and retry.'; }
    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
    async refresh() {
        this.busy = true;
        this.error = '';
        try {
            await refreshApex(this.result);
        } catch (e) {
            this.error = this.message(e);
        } finally {
            this.busy = false;
        }
    }
    async verify(event) {
        if (this.busy) return;
        const checkId = event.currentTarget.dataset.id;
        const applicationId = this.recordId;
        this.busy = true;
        this.error = '';
        let saved = false;
        try {
            await verifyCheck({ applicationId, checkId });
            saved = true;
            await Promise.all([refreshApex(this.result),
                notifyRecordUpdateAvailable([{ recordId: applicationId }, { recordId: checkId }])]);
            if (!this.error) this.toast('Document verified', 'Checklist updated.', 'success');
        } catch (e) {
            this.error = (saved ? 'Saved. Refresh the page to see the latest checks. ' : '') + this.message(e);
            this.toast(saved ? 'Refresh needed' : 'Unable to verify', this.error, saved ? 'warning' : 'error');
        } finally {
            this.busy = false;
        }
    }
}
