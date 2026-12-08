import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import getParentOptions from '@salesforce/apex/GenericDependentDropdownController.getParentOptions';
import getChildOptions from '@salesforce/apex/GenericDependentDropdownController.getChildOptions';
import updateRecordAssignment from '@salesforce/apex/GenericDependentDropdownController.updateRecordAssignment';

export default class GenericDependentDropdown extends LightningElement {
    @api recordId;
    @api objectApiName;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            const pageRecordId = currentPageReference.attributes?.recordId || currentPageReference.state?.c__recordId;
            if (!this.recordId && pageRecordId) {
                this.recordId = pageRecordId;
            }
        }
    }

    // UI Configuration
    @api cardTitle = 'Assign Group/User ';
    @api cardIcon = 'standard:user';
    @api parentDropdownLabel = 'Assigned Group';
    @api childDropdownLabel = 'Assigned User';
    @api parentPlaceholder = '-- Select --';
    @api childPlaceholder = '-- Select --';
    @api isRequired = false;

    // Parent Object Configuration
    @api parentObjectApiName = 'Group';
    @api parentLabelFieldApiName = 'Name';
    @api parentValueFieldApiName = 'Id';
    @api parentFilterCriteria = "Type = 'Queue'";
    @api parentOrderByField = 'Name';

    // Child Object Configuration
    @api childObjectApiName = 'GroupMember';
    @api childLabelFieldApiName = 'Id';
    @api childValueFieldApiName = 'UserOrGroupId';
    @api childParentFilterField = 'GroupId';
    @api childAdditionalFilter = '';

    // Junction Configuration
    _isJunction = true;
    @api
    get isJunction() {
        return this._isJunction;
    }
    set isJunction(value) {
        this._isJunction = value === true || value === 'true';
    }

    @api targetObjectApiName = 'User';
    @api targetIdFieldApiName = 'Id';
    @api targetLabelFieldApiName = 'Name';

    @api selectedParentId = '';
    @api selectedChildId = '';

    @track parentOptions = [];
    @track childOptions = [];
    isLoading = false;
    hasNoChildren = false;

    @wire(getParentOptions, {
        objectApiName: '$parentObjectApiName',
        labelFieldApiName: '$parentLabelFieldApiName',
        valueFieldApiName: '$parentValueFieldApiName',
        filterCriteria: '$parentFilterCriteria',
        orderByField: '$parentOrderByField'
    })
    wiredParents({ error, data }) {
        if (data) {
            this.parentOptions = data;
        } else if (error) {
            console.error('Error fetching parent options:', error);
        }
    }

    get isChildDisabled() {
        return !this.selectedParentId || this.childOptions.length === 0;
    }

    // Enable button as long as the Group is selected
    get isSaveDisabled() {
        return !this.selectedParentId || this.isLoading;
    }

    handleParentChange(event) {
        this.selectedParentId = event.detail.value;
        this.selectedChildId = ''; // Reset user on queue change
        this.childOptions = [];
        this.hasNoChildren = false;

        if (this.selectedParentId) {
            this.fetchChildren(this.selectedParentId);
        }
    }

    handleChildChange(event) {
        this.selectedChildId = event.detail.value;
    }

    async fetchChildren(parentId) {
        this.isLoading = true;
        try {
            const results = await getChildOptions({
                selectedParentId: parentId,
                childObjectApiName: this.childObjectApiName,
                childLabelFieldApiName: this.childLabelFieldApiName,
                childValueFieldApiName: this.childValueFieldApiName,
                childParentFilterField: this.childParentFilterField,
                additionalFilter: this.childAdditionalFilter,
                isJunction: this.isJunction,
                targetObjectApiName: this.targetObjectApiName,
                targetIdFieldApiName: this.targetIdFieldApiName,
                targetLabelFieldApiName: this.targetLabelFieldApiName
            });

            this.childOptions = results;
            this.hasNoChildren = results.length === 0;
        } catch (err) {
            console.error('Error querying child options:', err);
            this.childOptions = [];
        } finally {
            this.isLoading = false;
        }
    }

    getEffectiveRecordId() {
        if (this.recordId) {
            return this.recordId;
        }
        const match = window.location.pathname.match(/\/r\/[a-zA-Z0-9_]+\/([a-zA-Z0-9]{15,18})\//);
        return match ? match[1] : null;
    }

    handleSave() {
        const effectiveId = this.getEffectiveRecordId();
        this.isLoading = true;

        updateRecordAssignment({
            recordId: effectiveId,
            selectedGroupId: this.selectedParentId,
            selectedUserId: this.selectedChildId ? this.selectedChildId : null
        })
            .then(async () => {
                await notifyRecordUpdateAvailable([{ recordId: effectiveId }]);
            })
            .catch(error => {
                console.error('Error updating assignment:', error);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }
}