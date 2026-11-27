public class OverdueCollectionBatch implements Database.Batchable<SObject> {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Is_NPA__c, NPA_Category__c
            FROM Loan_Account__c
        ]);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {

        Set<Id> loanIds = new Set<Id>();

        for (SObject record : scope) {
            loanIds.add((Id) record.get('Id'));
        }

        Map<Id, Decimal> paidTotals = new Map<Id, Decimal>();
        Map<Id, Loan_Account__c> loanUpdates = new Map<Id, Loan_Account__c>();
        Map<Id, Decimal> overdueTotals = new Map<Id, Decimal>();
        Map<Id, Integer> maximumDPD = new Map<Id, Integer>();

        List<EMI_Schedule__c> overdueEMIs = [
            SELECT Id, Loan_Account__c, Due_Date__c,
                   Amount__c, Status__c
            FROM EMI_Schedule__c
            WHERE Loan_Account__c IN :loanIds
            AND Due_Date__c < TODAY
        ];

        Set<Id> emiIds = new Set<Id>();

        for (EMI_Schedule__c emi : overdueEMIs) {
            emiIds.add(emi.Id);
        }

        if (!emiIds.isEmpty()) {
            for (AggregateResult ar : [
                SELECT EMI_Schedule__c emiId,
                       SUM(Paid_Amount__c) totalPaid
                FROM Payment__c
                WHERE EMI_Schedule__c IN :emiIds
                GROUP BY EMI_Schedule__c
            ]) {
                paidTotals.put(
                    (Id) ar.get('emiId'),
                    (Decimal) ar.get('totalPaid')
                );
            }
        }

        List<EMI_Schedule__c> emiUpdates = new List<EMI_Schedule__c>();

        for (EMI_Schedule__c emi : overdueEMIs) {

            Decimal paid = paidTotals.containsKey(emi.Id)
                ? paidTotals.get(emi.Id) : 0;

            Decimal due = emi.Amount__c == null ? 0 : emi.Amount__c;
            Decimal unpaid = due - paid;

            if (unpaid <= 0) {
                if (emi.Status__c != 'Paid') {
                    emiUpdates.add(new EMI_Schedule__c(
                        Id = emi.Id,
                        Status__c = 'Paid'
                    ));
                }
                continue;
            }

            String newStatus = paid > 0
                ? 'Partially Paid'
                : 'Overdue';

            if (emi.Status__c != newStatus) {
                emiUpdates.add(new EMI_Schedule__c(
                    Id = emi.Id,
                    Status__c = newStatus
                ));
            }

            Id loanId = emi.Loan_Account__c;

            Decimal currentTotal = overdueTotals.containsKey(loanId)
                ? overdueTotals.get(loanId) : 0;

            overdueTotals.put(loanId, currentTotal + unpaid);

            Integer dpd = emi.Due_Date__c.daysBetween(Date.today());

            if (!maximumDPD.containsKey(loanId) ||
                dpd > maximumDPD.get(loanId)) {

                maximumDPD.put(loanId, dpd);
            }
        }

        Map<Id, Collection_Case__c> existingCases =
            new Map<Id, Collection_Case__c>();

        for (Collection_Case__c c : [
            SELECT Id, Loan_Account__c,
                   Overdue_Amount__c, DPD__c
            FROM Collection_Case__c
            WHERE Loan_Account__c IN :loanIds
        ]) {
            if (!existingCases.containsKey(c.Loan_Account__c)) {
                existingCases.put(c.Loan_Account__c, c);
            }
        }

        List<Collection_Case__c> casesToInsert =
            new List<Collection_Case__c>();

        List<Collection_Case__c> casesToUpdate =
            new List<Collection_Case__c>();

        for (SObject record : scope) {

            Loan_Account__c loan = (Loan_Account__c) record;

            Decimal overdue = overdueTotals.containsKey(loan.Id)
                ? overdueTotals.get(loan.Id) : 0;

            Integer dpd = maximumDPD.containsKey(loan.Id)
                ? maximumDPD.get(loan.Id) : 0;

            Boolean isNPA = dpd > 90;

            String category;

            if (dpd <= 90) {
                category = 'Standard';
            } else if (dpd <= 365) {
                category = 'Sub-Standard';
            } else if (dpd <= 730) {
                category = 'Doubtful';
            } else {
                category = 'Loss';
            }

            if (loan.Is_NPA__c != isNPA ||
                loan.NPA_Category__c != category) {

                loanUpdates.put(loan.Id, new Loan_Account__c(
                    Id = loan.Id,
                    Is_NPA__c = isNPA,
                    NPA_Category__c = category
                ));
            }

            if (existingCases.containsKey(loan.Id)) {

                Collection_Case__c existingCase =
                    existingCases.get(loan.Id);

                if (existingCase.Overdue_Amount__c != overdue ||
                    existingCase.DPD__c != dpd) {

                    casesToUpdate.add(new Collection_Case__c(
                        Id = existingCase.Id,
                        Overdue_Amount__c = overdue,
                        DPD__c = dpd
                    ));
                }

            } else if (overdue > 0) {

                casesToInsert.add(new Collection_Case__c(
                    Loan_Account__c = loan.Id,
                    Overdue_Amount__c = overdue,
                    DPD__c = dpd
                ));
            }
        }

        if (!emiUpdates.isEmpty()) {
            update emiUpdates;
        }

        if (!loanUpdates.isEmpty()) {
            update loanUpdates.values();
        }

        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate;
        }

        if (!casesToInsert.isEmpty()) {
            insert casesToInsert;
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Overdue Collection Batch Completed');
    }
}