public class EMIGenerator {

    public static void generateEMIs(
        List<Loan_Account__c> newLoans,
        Map<Id, Loan_Account__c> oldMap
    ) {
        Set<Id> loanIds = new Set<Id>();

        for (Loan_Account__c loan : newLoans) {
            if (loan.Disbursement_Date__c != null &&
                oldMap.get(loan.Id).Disbursement_Date__c == null) {
                loanIds.add(loan.Id);
            }
        }

        if (loanIds.isEmpty()) return;

        for (EMI_Schedule__c emi : [
            SELECT Loan_Account__c
            FROM EMI_Schedule__c
            WHERE Loan_Account__c IN :loanIds
        ]) {
            loanIds.remove(emi.Loan_Account__c);
        }

        if (loanIds.isEmpty()) return;

        List<EMI_Schedule__c> emiList = new List<EMI_Schedule__c>();

        for (Loan_Account__c loan : [
            SELECT Id, Disbursement_Date__c,
                   Loan_Application__r.Amount__c,
                   Loan_Application__r.Tenure__c,
                   Loan_Application__r.Interest_Rate__c
            FROM Loan_Account__c
            WHERE Id IN :loanIds
        ]) {
            if (loan.Loan_Application__r == null) continue;

            Decimal balance = loan.Loan_Application__r.Amount__c;
            Decimal annualRate = loan.Loan_Application__r.Interest_Rate__c;
            Decimal tenureValue = loan.Loan_Application__r.Tenure__c;

            if (balance == null || balance <= 0 ||
                annualRate == null || annualRate < 0 ||
                tenureValue == null || tenureValue <= 0) {
                continue;
            }

            Integer months = tenureValue.intValue();
            Decimal monthlyRate = annualRate / 1200;
            Decimal monthlyEMI;

            if (monthlyRate == 0) {
                monthlyEMI = (balance / months).setScale(2);
            } else {
                Decimal factor = 1;

                for (Integer i = 0; i < months; i++) {
                    factor = factor * (1 + monthlyRate);
                }

                monthlyEMI = (
                    balance * monthlyRate * factor / (factor - 1)
                ).setScale(2);
            }

            for (Integer i = 1; i <= months; i++) {
                Decimal interest = (balance * monthlyRate).setScale(2);
                Decimal principal = (monthlyEMI - interest).setScale(2);

                if (i == months || principal > balance) {
                    principal = balance;
                }

                Decimal amount = principal + interest;

                emiList.add(new EMI_Schedule__c(
                    Loan_Account__c = loan.Id,
                    Due_Date__c = loan.Disbursement_Date__c.addMonths(i),
                    Amount__c = amount,
                    Principal__c = principal,
                    Interest__c = interest,
                    Status__c = 'Upcoming'
                ));

                balance = balance - principal;
            }
        }

        if (!emiList.isEmpty()) {
            insert emiList;
        }
    }
}