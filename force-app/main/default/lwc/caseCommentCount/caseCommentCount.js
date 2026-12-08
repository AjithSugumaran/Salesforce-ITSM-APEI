import { LightningElement, api, wire } from 'lwc';
import getCommentCount from '@salesforce/apex/CaseCommentCountController.getCommentCount';

export default class CaseCommentCount extends LightningElement {
    @api recordId;

    count;
    hasError = false;
    errorMessage = '';

    @wire(getCommentCount, { caseId: '$recordId' })
    wiredCount({ data, error }) {
        if (data !== undefined) {
            this.count = data;
            this.hasError = false;
        } else if (error) {
            this.hasError = true;
            this.errorMessage = error.body?.message || 'Unable to load comment count.';
        }
    }

    get countLabel() {
        return this.count === 1 ? '1 Comment' : `${this.count ?? 0} Comments`;
    }
}