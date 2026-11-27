
import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import NAME from '@salesforce/schema/Loan_Application__c.Name';
import STATUS from '@salesforce/schema/Loan_Application__c.Status__c';
import TYPE from '@salesforce/schema/Loan_Application__c.Type__c';
import AMOUNT from '@salesforce/schema/Loan_Application__c.Amount__c';
import APPROVAL from '@salesforce/schema/Loan_Application__c.Approval_Level__c';

const FIELDS = [NAME, STATUS, TYPE, AMOUNT, APPROVAL];

export default class LoanApplicationTracker extends LightningElement {
    @api recordId;

    application;
    error;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredApplication({ data, error }) {
        if (data) {
            this.application = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.application = undefined;
        }
    }

    get applicationName() {
        return getFieldValue(this.application, NAME) || 'Loan Application';
    }

    get status() {
        return getFieldValue(this.application, STATUS) || 'Draft';
    }

    get loanType() {
        return getFieldValue(this.application, TYPE) || 'Not specified';
    }

    get amount() {
        return getFieldValue(this.application, AMOUNT) || 0;
    }

    get approvalLevel() {
        return getFieldValue(this.application, APPROVAL) || 'Not assigned';
    }

    get currentStep() {
        return this.status;
    }

    get isRejected() {
        return this.status === 'Rejected';
    }

    get statusClass() {
        if (['Approved', 'Sanctioned', 'Disbursed'].includes(this.status)) {
            return 'status success';
        }

        if (this.status === 'Rejected') {
            return 'status danger';
        }

        return 'status pending';
    }

    get nextStep() {
        switch (this.status) {
            case 'Draft':
                return 'Complete and submit the loan application.';
            case 'Submitted':
                return 'Waiting for eligibility and credit review.';
            case 'Under Review':
                return 'Waiting for Credit Manager or VP approval.';
            case 'Approved':
                return 'Proceed with sanction processing.';
            case 'Sanctioned':
                return 'Complete loan disbursement.';
            case 'Disbursed':
                return 'Track EMI payments and repayment schedule.';
            case 'Rejected':
                return 'Review the rejection decision.';
            default:
                return 'Check the application status.';
        }
    }
}
