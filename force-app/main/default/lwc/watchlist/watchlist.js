import { LightningElement, wire, track, api } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getWatchlist from '@salesforce/apex/WatchlistController.getWatchlist';
import searchUsers from '@salesforce/apex/WatchlistController.searchUsers';
import createSubscription from '@salesforce/apex/WatchlistController.createSubscription';
import deleteSubscription from '@salesforce/apex/WatchlistController.deleteSubscription';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Watchlist extends LightningElement {
    @api recordId;

    @track watchlistEntries = [];
    @track hasError = false;
    @track errorMessage = '';
    wiredResult;

    @track showModal = false;
    @track searchTerm = '';
    @track searchResults = [];
    @track selectedUser = null;
    @track searchError = '';
    @track searchLoading = false;
    @track addDisabled = true;
    searchTimeout;

    @track showDeleteConfirm = false;
    @track subscriptionToDelete = null;

    @wire(CurrentPageReference)
    setPageReference(currentPageReference) {
        if (currentPageReference && !this.recordId) {
            const rid = currentPageReference.attributes?.recordId || currentPageReference.state?.recordId;
            if (rid) {
                this.recordId = rid;
            }
        }
    }

    @wire(getWatchlist, { recordId: '$recordId' })
    wiredWatchlist(result) {
        this.wiredResult = result;
        if (result.data) {
            this.watchlistEntries = result.data;
            this.hasError = false;
        } else if (result.error) {
            this.hasError = true;
            this.errorMessage = result.error.body?.message || String(result.error);
        }
    }

    get hasData() {
        return Array.isArray(this.watchlistEntries) && this.watchlistEntries.length > 0;
    }

    get hasSearchResults() {
        return Array.isArray(this.searchResults) && this.searchResults.length > 0;
    }

    get hasRecordContext() {
        return !!this.recordId;
    }

    get newButtonDisabled() {
        return !this.recordId;
    }

    get deleteConfirmName() {
        return (this.subscriptionToDelete && this.subscriptionToDelete.name) ? this.subscriptionToDelete.name : '';
    }

connectedCallback() {}

openModal() {
    this.showModal = true;

    this.searchTerm = '';
    this.searchResults = [];
    this.selectedUser = null;
    this.searchError = '';
    this.searchLoading = false;
    this.addDisabled = true;
}

closeModal() {
    this.showModal = false;
    this.searchTerm = '';
    this.searchResults = [];
    this.selectedUser = null;
    this.searchError = '';
}

    onSearchInput(event) {
        this.searchTerm = (event.target && event.target.value != null) ? event.target.value : '';
        this.selectedUser = null;
        this.addDisabled = true;
        this.searchError = '';

        if (this.searchTimeout) {
            clearTimeout(this.searchTimeout);
        }
        if (!this.searchTerm.trim()) {
            this.searchResults = [];
            this.searchLoading = false;
            return;
        }

        this.searchLoading = true;
        this.searchTimeout = setTimeout(() => {
            this.doSearch();
        }, 300);
    }

    async doSearch() {
        const term = this.searchTerm.trim();
        if (!term) {
            this.searchResults = [];
            this.searchLoading = false;
            return;
        }
        try {
            const results = await searchUsers({ searchTerm: term });
            this.searchResults = results || [];
            this.searchError = this.searchResults.length === 0 ? 'No users found. Try a different name or email.' : '';
        } catch (e) {
            this.searchResults = [];
            this.searchError = e.body?.message || String(e);
        }
        this.searchLoading = false;
    }

    onSelectUser(event) {
        const id = event.currentTarget.dataset.id;
        const user = this.searchResults.find(r => r.id === id);
        if (user) {
            this.selectedUser = user;
            this.addDisabled = false;
            this.searchResults = [];
            this.searchTerm = user.name + ' (' + (user.email || '') + ')';
            this.searchError = '';
        }
    }

    clearSelection() {
        this.selectedUser = null;
        this.searchTerm = '';
        this.searchResults = [];
        this.addDisabled = true;
        this.searchError = '';
    }

    async addSubscription() {
        const subscriberUserId = this.selectedUser?.id;
        if (!subscriberUserId || !this.recordId) return;
        this.addDisabled = true;
        try {
            await createSubscription({
                recordId: this.recordId,
                subscriberUserId: subscriberUserId
            });
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'Added to watchlist.',
                variant: 'success'
            }));
            this.closeModal();
            return refreshApex(this.wiredResult);
        } catch (e) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: e.body?.message || String(e),
                variant: 'error'
            }));
            this.addDisabled = false;
        }
    }

    handleDeleteClick(event) {
        const id = event.currentTarget.dataset.id;
        const name = event.currentTarget.dataset.name || '';
        const entry = this.watchlistEntries.find(e => e.id === id);
        if (entry) {
            this.subscriptionToDelete = { id: entry.id, name: entry.name };
            this.showDeleteConfirm = true;
        }
    }

    cancelDelete() {
        this.showDeleteConfirm = false;
        this.subscriptionToDelete = null;
    }

    async confirmDelete() {
        if (!this.subscriptionToDelete || !this.recordId) return;
        const subscriptionId = this.subscriptionToDelete.id;
        try {
            await deleteSubscription({
                recordId: this.recordId,
                subscriptionId: subscriptionId
            });
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: 'Removed from watchlist.',
                variant: 'success'
            }));
            this.cancelDelete();
            return refreshApex(this.wiredResult);
        } catch (e) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: e.body?.message || String(e),
                variant: 'error'
            }));
        }
    }
}