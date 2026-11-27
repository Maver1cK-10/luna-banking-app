
import { LightningElement, api, wire } from 'lwc';
import getEMIs from '@salesforce/apex/EMICalendarController.getEMIs';
import { refreshApex } from '@salesforce/apex';

export default class EmiCalendar extends LightningElement {
    @api recordId;

    emiRecords = [];
    error;
    wiredResult;
    isLoading = true;

    columns = [
        {
            label: 'EMI Number',
            fieldName: 'Name',
            type: 'text'
        },
        {
            label: 'Due Date',
            fieldName: 'Due_Date__c',
            type: 'date-local',
            typeAttributes: {
                year: 'numeric',
                month: 'short',
                day: '2-digit'
            }
        },
        {
            label: 'EMI Amount',
            fieldName: 'Amount__c',
            type: 'currency',
            typeAttributes: {
                currencyCode: 'USD'
            }
        },
        {
            label: 'Principal',
            fieldName: 'Principal__c',
            type: 'currency',
            typeAttributes: {
                currencyCode: 'USD'
            }
        },
        {
            label: 'Interest',
            fieldName: 'Interest__c',
            type: 'currency',
            typeAttributes: {
                currencyCode: 'USD'
            }
        },
        {
            label: 'Status',
            fieldName: 'Status__c',
            type: 'text'
        }
    ];

    @wire(getEMIs, { loanAccountId: '$recordId' })
    wiredEMIs(result) {
        this.wiredResult = result;

        if (result.data) {
            this.emiRecords = result.data;
            this.error = undefined;
            this.isLoading = false;
        } else if (result.error) {
            this.error = result.error;
            this.emiRecords = [];
            this.isLoading = false;
        }
    }

    get totalEMIs() {
        return this.emiRecords.length;
    }

    get paidCount() {
        return this.emiRecords.filter(
            emi => emi.Status__c === 'Paid'
        ).length;
    }

    get overdueCount() {
        return this.emiRecords.filter(
            emi => emi.Status__c === 'Overdue'
        ).length;
    }

    get upcomingCount() {
        return this.emiRecords.filter(
            emi => emi.Status__c === 'Upcoming'
        ).length;
    }

    get partiallyPaidCount() {
        return this.emiRecords.filter(
            emi => emi.Status__c === 'Partially Paid'
        ).length;
    }

    get hasRecords() {
        return this.emiRecords.length > 0;
    }

    get hasError() {
        return this.error !== undefined;
    }

    async handleRefresh() {
        if (this.wiredResult) {
            this.isLoading = true;

            try {
                await refreshApex(this.wiredResult);
            } finally {
                this.isLoading = false;
            }
        }
    }
}
