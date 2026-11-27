
import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import NAME from '@salesforce/schema/Customer__c.Name';
import SCORE from '@salesforce/schema/Customer__c.Credit_Score__c';

const FIELDS = [NAME, SCORE];

export default class CreditScoreWidget extends LightningElement {
    @api recordId;

    customer;
    error;
    loading = true;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredCustomer({ data, error }) {
        if (data) {
            this.customer = data;
            this.error = undefined;
            this.loading = false;
        } else if (error) {
            this.customer = undefined;
            this.error = error;
            this.loading = false;
        }
    }

    get customerName() {
        return getFieldValue(this.customer, NAME) || 'Customer';
    }

    get score() {
        return getFieldValue(this.customer, SCORE);
    }

    get hasScore() {
        return this.score !== null && this.score !== undefined;
    }

    get riskBand() {
        if (!this.hasScore) return 'Not Available';
        if (this.score >= 750) return 'Excellent';
        if (this.score >= 700) return 'Good';
        if (this.score >= 650) return 'Fair';
        return 'High Risk';
    }

    get scorePercent() {
        if (!this.hasScore) return 0;
        return Math.min(100, Math.max(0, ((this.score - 300) / 600) * 100));
    }

    get gaugeStyle() {
        return `--score-progress: ${this.scorePercent}%;`;
    }

    get badgeClass() {
        if (!this.hasScore) return 'risk neutral';
        if (this.score >= 750) return 'risk excellent';
        if (this.score >= 700) return 'risk good';
        if (this.score >= 650) return 'risk fair';
        return 'risk high';
    }

    get recommendation() {
        if (!this.hasScore) {
            return 'Credit score is not available yet.';
        }
        if (this.score >= 750) {
            return 'Strong credit profile. Maintain timely repayments.';
        }
        if (this.score >= 700) {
            return 'Good profile. Continue paying all installments on time.';
        }
        if (this.score >= 650) {
            return 'Reduce outstanding debt and avoid missed payments.';
        }
        return 'Review overdue payments and reduce credit utilization.';
    }

    get hasError() {
        return this.error !== undefined;
    }
}
