import { LightningElement, track } from 'lwc';

import createRequest from
    '@salesforce/apex/EIReportingIssueController.createRequest';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class EiReportingIssue extends LightningElement {

    @track formData = {};
    @track isLoading = false;

    contactId;

    issueTypeOptions = [
        { label: 'Numbers or information appear incorrect', value: 'Numbers or information appear incorrect' },
        { label: 'Information is incorrect', value: 'Information is incorrect' },
        { label: 'Information is missing', value: 'Information is missing' },
        { label: 'A report or feature isn’t working', value: 'A report or feature isn’t working' },
        { label: 'Information is outdated or not refreshing', value: 'Information is outdated or not refreshing' }
    ];

    incorrectOptions = [
        'Count or total',
        'Percentage or rate',
        'Individual student or record information',
        'Comparison between groups or time periods',
        'Financial amount',
        'Other…'
    ].map(v => ({ label: v, value: v }));

    missingLocationOptions = [
        'Report or dashboard',
        'Data extract or file',
        'Business application',
        'Not sure',
        'Other…'
    ].map(v => ({ label: v, value: v }));

    missingInformationOptions = [
        'Students or individual records',
        'Programs or campuses',
        'Dates or reporting periods',
        'Metrics or calculations',
        'Columns or fields',
        'Other…'
    ].map(v => ({ label: v, value: v }));

    previouslyAvailableOptions = [
        { label: 'Yes, it was available before', value: 'Yes, it was available before' },
        { label: 'No, it has never been available', value: 'No, it has never been available' }
    ];

    featureOptions = [
        'An error message appears',
        'The report or page won’t open',
        'A filter or selection doesn’t work',
        'A button or feature doesn’t respond',
        'The report is blank',
        'Export or download fails',
        'Other…'
    ].map(v => ({ label: v, value: v }));

    frequencyOptions = [
        'Every time',
        'Sometimes',
        'Happened once',
        'Not sure'
    ].map(v => ({ label: v, value: v }));

    outdatedOptions = [
        'Entire report or dataset',
        'Specific metric or calculation',
        'Student or individual records',
        'Specific reporting period',
        'Not sure',
        'Other…'
    ].map(v => ({ label: v, value: v }));

    expectedUpdateOptions = [
        'Today',
        'Yesterday',
        'At the last scheduled refresh',
        'At the start of a new reporting period',
        'Not sure'
    ].map(v => ({ label: v, value: v }));

    affectedOptions = [
        'Just me',
        'My team',
        'Multiple departments',
        'Entire academic unit',
        'Multiple academic units',
        'Not sure'
    ].map(v => ({ label: v, value: v }));

    workImpactOptions = [
        'I cannot complete essential work',
        'Incorrect information is affecting business decisions',
        'I can continue working, but it requires extra effort',
        'The issue causes a minor inconvenience',
        'Not sure'
    ].map(v => ({ label: v, value: v }));

    alternativeOptions = [
        'Yes, without much additional effort',
        'Yes, but it requires significant manual effort',
        'No, the work cannot be completed',
        'Not sure'
    ].map(v => ({ label: v, value: v }));

    deadlineOptions = [
        'Regulatory or compliance requirement',
        'Financial reporting',
        'Leadership decision',
        'Operational deadline',
        'Other…'
    ].map(v => ({ label: v, value: v }));

    yesNoOptions = [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' },
        { label: 'Not sure', value: 'Not sure' }
    ];

    get showIncorrectInformation() {
        return [
            'Numbers or information appear incorrect',
            'Information is incorrect'
        ].includes(this.formData.issueType);
    }

    get showMissingInformation() {
        return this.formData.issueType === 'Information is missing';
    }

    get showFeatureNotWorking() {
        return this.formData.issueType === 'A report or feature isn’t working';
    }

    get showOutdatedInformation() {
        return this.formData.issueType === 'Information is outdated or not refreshing';
    }

    get showErrorMessage() {
        return this.formData.featureError === 'An error message appears';
    }

    get showBusinessDeadline() {
        return this.formData.businessDeadline === 'Yes';
    }

    handleChange(event) {
        const field = event.target.name;

        this.formData = {
            ...this.formData,
            [field]: event.detail?.value ?? event.target.value
        };
    }

    handleIssueTypeChange(event) {
        this.formData = {
            ...this.formData,
            issueType: event.detail.value
        };
    }

    handleFeatureErrorChange(event) {
        this.formData = {
            ...this.formData,
            featureError: event.detail.value,
            errorMessage: ''
        };
    }

    handleDeadlineChange(event) {
        this.formData = {
            ...this.formData,
            businessDeadline: event.detail.value,
            deadlineType: '',
            deadlineDate: null
        };
    }

    handleContactChange(event) {
        this.contactId = event.detail.recordId;
    }

    validateForm() {
        return [...this.template.querySelectorAll(
            'lightning-input, lightning-combobox, lightning-textarea'
        )].reduce((valid, field) => {
            field.reportValidity();
            return field.checkValidity() && valid;
        }, true);
    }

    async handleSubmit() {

        if (!this.validateForm()) {
            this.showToast(
                'Validation Error',
                'Please complete all mandatory fields.',
                'error'
            );
            return;
        }

        this.isLoading = true;

        try {

            const caseId = await createRequest({
                requestJson: JSON.stringify(this.formData),
                businessContactId: this.contactId
            });

            this.showToast(
                'Success',
                'Reporting Issue Case created successfully. Case ID: ' + caseId,
                'success'
            );

            this.formData = {};
            this.contactId = null;

        } catch (error) {

            this.showToast(
                'Error',
                error.body?.message || error.message,
                'error'
            );

        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}