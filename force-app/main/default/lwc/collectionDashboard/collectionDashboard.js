
import { LightningElement, wire } from 'lwc';
import getCollectionCases from '@salesforce/apex/CollectionDashboardController.getCollectionCases';
import { refreshApex } from '@salesforce/apex';

const COLUMNS = [
    {
        label: 'Collection Case',
        fieldName: 'caseUrl',
        type: 'url',
        sortable: true,
        typeAttributes: {
            label: { fieldName: 'Name' },
            target: '_self'
        }
    },
    {
        label: 'Loan Account',
        fieldName: 'loanName',
        type: 'text',
        sortable: true
    },
    {
        label: 'Overdue Amount',
        fieldName: 'Overdue_Amount__c',
        type: 'currency',
        sortable: true,
        typeAttributes: {
            currencyCode: 'USD'
        }
    },
    {
        label: 'Days Past Due',
        fieldName: 'DPD__c',
        type: 'number',
        sortable: true
    },
    {
        label: 'Risk Level',
        fieldName: 'riskLevel',
        type: 'text',
        sortable: true
    }
];

export default class CollectionDashboard extends LightningElement {
    cases = [];
    error;
    wiredResult;
    isLoading = true;

    searchTerm = '';
    selectedRisk = 'All';
    sortBy = 'DPD__c';
    sortDirection = 'desc';

    columns = COLUMNS;

    riskOptions = [
        { label: 'All Cases', value: 'All' },
        { label: 'NPA - Critical', value: 'NPA - Critical' },
        { label: 'High Risk', value: 'High Risk' },
        { label: 'Medium Risk', value: 'Medium Risk' },
        { label: 'Early Overdue', value: 'Early Overdue' },
        { label: 'Current', value: 'Current' }
    ];

    @wire(getCollectionCases)
    wiredCases(result) {
        this.wiredResult = result;

        if (result.data) {
            this.cases = result.data.map(item => ({
                ...item,
                caseUrl: '/' + item.Id,
                loanName: item.Loan_Account__r
                    ? item.Loan_Account__r.Name
                    : 'Not assigned',
                riskLevel: this.getRiskLevel(item.DPD__c)
            }));

            this.error = undefined;
            this.isLoading = false;
        } else if (result.error) {
            this.cases = [];
            this.error = result.error;
            this.isLoading = false;
        }
    }

    getRiskLevel(dpd) {
        const days = Number(dpd) || 0;

        if (days > 90) return 'NPA - Critical';
        if (days > 60) return 'High Risk';
        if (days > 30) return 'Medium Risk';
        if (days > 0) return 'Early Overdue';

        return 'Current';
    }

    get filteredCases() {
        const search = this.searchTerm.toLowerCase();

        const result = this.cases.filter(item => {
            const matchesSearch =
                item.Name.toLowerCase().includes(search) ||
                item.loanName.toLowerCase().includes(search);

            const matchesRisk =
                this.selectedRisk === 'All' ||
                item.riskLevel === this.selectedRisk;

            return matchesSearch && matchesRisk;
        });

        const field = this.sortBy;
        const direction = this.sortDirection === 'asc' ? 1 : -1;

        return [...result].sort((a, b) => {
            const key = field === 'caseUrl' ? 'Name' : field;

            const x = a[key] ?? '';
            const y = b[key] ?? '';

            if (typeof x === 'number' && typeof y === 'number') {
                return (x - y) * direction;
            }

            return String(x).localeCompare(String(y)) * direction;
        });
    }

    get totalCases() {
        return this.cases.length;
    }

    get totalOverdue() {
        return this.cases.reduce(
            (total, item) =>
                total + (Number(item.Overdue_Amount__c) || 0),
            0
        );
    }

    get npaCases() {
        return this.cases.filter(
            item => Number(item.DPD__c) > 90
        ).length;
    }

    get highRiskCases() {
        return this.cases.filter(
            item => Number(item.DPD__c) > 60 &&
                    Number(item.DPD__c) <= 90
        ).length;
    }

    get earlyOverdueCases() {
        return this.cases.filter(
            item => Number(item.DPD__c) > 0 &&
                    Number(item.DPD__c) <= 30
        ).length;
    }

    get filteredCount() {
        return this.filteredCases.length;
    }

    get hasRecords() {
        return this.filteredCases.length > 0;
    }

    get hasError() {
        return this.error !== undefined;
    }

    handleSearch(event) {
        this.searchTerm = event.target.value || '';
    }

    handleRiskChange(event) {
        this.selectedRisk = event.detail.value;
    }

    handleSort(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
    }

    handleReset() {
        this.searchTerm = '';
        this.selectedRisk = 'All';
        this.sortBy = 'DPD__c';
        this.sortDirection = 'desc';
    }

    async handleRefresh() {
        if (!this.wiredResult) return;

        this.isLoading = true;

        try {
            await refreshApex(this.wiredResult);
        } catch (e) {
            this.error = e;
        } finally {
            this.isLoading = false;
        }
    }
}
