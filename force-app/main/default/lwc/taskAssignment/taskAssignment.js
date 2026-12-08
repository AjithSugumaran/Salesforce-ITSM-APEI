import { LightningElement, api, track, wire } from 'lwc';
import getTaskQueues from '@salesforce/apex/TaskAssignmentController.getTaskQueues';
import getTaskQueueFromRecord from '@salesforce/apex/TaskAssignmentController.getTaskQueueFromRecord';
import getActiveUsersByQueue from '@salesforce/apex/TaskAssignmentController.getActiveUsersByQueue';

export default class TaskAssignment extends LightningElement {
    @api recordId;
    @api selectedQueueId;
    @api selectedUserId;

    @track queueOptions = [];
    @track userOptions = [];
    @track showUsers = false;
    @track message = '';

    connectedCallback() {
        this.loadDefaultQueue();
    }

    @wire(getTaskQueues)
    wiredQueues({ data, error }) {
        if (data) {
            this.queueOptions = data;
        } else if (error) {
            this.message = error.body?.message || 'Error loading queues';
        }
    }

    loadDefaultQueue() {
        getTaskQueueFromRecord({ taskId: this.recordId })
            .then(result => {
                if (result) {
                    this.selectedQueueId = result;
                    this.showUsers = true;
                    this.loadUsers(result);
                } else {
                    this.selectedQueueId = '';
                    this.showUsers = false;
                    this.userOptions = [];
                }
            })
            .catch(error => {
                this.message = error.body?.message || 'Error loading default queue';
            });
    }

    handleQueueChange(event) {
        this.selectedQueueId = event.detail.value;
        this.selectedUserId = '';
        this.message = '';

        if (this.selectedQueueId) {
            this.showUsers = true;
            this.loadUsers(this.selectedQueueId);
        } else {
            this.showUsers = false;
            this.userOptions = [];
        }
    }

    handleUserChange(event) {
        this.selectedUserId = event.detail.value;
        this.message = '';
    }

    loadUsers(queueId) {
        getActiveUsersByQueue({ queueId: queueId })
            .then(result => {
                this.userOptions = result;
                if (!result || result.length === 0) {
                    this.message = 'No active users found in this queue.';
                } else {
                    this.message = '';
                }
            })
            .catch(error => {
                this.message = error.body?.message || 'Error loading users';
            });
    }
}