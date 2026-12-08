import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { FlowAttributeChangeEvent } from 'lightning/flowSupport';
import getRecordField from '@salesforce/apex/DynamicDisplayController.getRecordField';

export default class DynamicDisplay extends LightningElement {
    @api displayLabel;
    
    @api objectName;
    @api fieldToReturn;
    @api fieldToCompare;

    _compareValue;

    @api
    get compareValue() {
        return this._compareValue;
    }

    set compareValue(value) {
        if (value !== this._compareValue) {
            this._compareValue = value;
            
            if (this.fieldToCompare && this.fieldToCompare.toLowerCase() !== 'id') {
                
                if (this.isValidValue(this._compareValue)) {
                    this.fetchDataViaApex();
                } else {
                    this.notifyFlow(undefined);
                    this.errorMessage = undefined;
                    this.isLoading = false; 
                }
            }
        }
    }

    _displayValue; 
    errorMessage;
    isLoading = true;

    @api 
    get displayValue() {
        return this._displayValue;
    }

    notifyFlow(newValue) {
        this._displayValue = newValue;
        this.dispatchEvent(new FlowAttributeChangeEvent('displayValue', this._displayValue));
    }

    isValidValue(val) {
        return val !== null && val !== undefined && String(val).trim() !== '';
    }

    get dynamicFields() {
        return this.objectName && this.fieldToReturn ? [`${this.objectName}.${this.fieldToReturn}`] : undefined;
    }

    get wireRecordId() {
        if (this.fieldToCompare?.toLowerCase() === 'id' && this.isValidValue(this.compareValue)) {
            return this.compareValue;
        }
        return undefined; 
    }

    @wire(getRecord, { recordId: '$wireRecordId', fields: '$dynamicFields' })
    wiredRecord({ error, data }) {
        if (data) {
            console.log('data-', JSON.stringify(data));
            let rawVal;
            if (this.fieldToReturn.includes('.')) {
                const parts = this.fieldToReturn.split('.');
                // rawVal = data.fields[parts[0]]?.value?.fields?.[parts[1]]?.value;

                rawVal = parts.reduce((acc, key, index) => {
                    if (!acc) return undefined;

                    if (index === 0) {
                        return acc[key]?.value;
                    }
                    
                    return acc?.fields?.[key]?.value;
                }, data.fields);
            } else {
                rawVal = data.fields[this.fieldToReturn]?.value;
            }
            
            const finalVal = (rawVal !== null && rawVal !== undefined) ? String(rawVal) : undefined;
            
            this.notifyFlow(finalVal);
            this.errorMessage = undefined;
            this.isLoading = false;
        } else if (error) {
            this.errorMessage = error.body?.message || error.message;
            this.isLoading = false;
        }
    }

    connectedCallback() {
        if (this.fieldToCompare?.toLowerCase() !== 'id') {
            if (this.isValidValue(this.compareValue)) {
                this.fetchDataViaApex();
            } else {
                this.isLoading = false;
            }
        } else if (this.fieldToCompare?.toLowerCase() === 'id' && !this.isValidValue(this.compareValue)) {
            this.isLoading = false;
        }
    }

    fetchDataViaApex() {
        this.isLoading = true;
        getRecordField({
            objectName: this.objectName,
            fieldToReturn: this.fieldToReturn,
            fieldToCompare: this.fieldToCompare,
            compareValue: this.compareValue
        })
        .then(result => {
            console.log('result-', JSON.stringify(result));
            this.notifyFlow(result);
            this.errorMessage = undefined;
        })
        .catch(error => {
            console.log('error-', JSON.stringify(error));
            this.errorMessage = error.body?.message || error.message;
            this.notifyFlow(undefined); 
        })
        .finally(() => {
            this.isLoading = false;
        });
    }
}