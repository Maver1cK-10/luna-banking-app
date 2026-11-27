public class LoanApplicationHandler {

    public static void createLoanAccounts(
        List<Loan_Application__c> newApps,
        Map<Id, Loan_Application__c> oldMap
    ) {

        Set<Id> approvedIds = new Set<Id>();

        // Find newly approved applications
        for (Loan_Application__c app : newApps) {
            if (app.Status__c == 'Approved' &&
                oldMap.get(app.Id).Status__c != 'Approved') {

                approvedIds.add(app.Id);
            }
        }

        if (approvedIds.isEmpty()) {
            return;
        }

        // Exclude applications that already have loan accounts
        for (Loan_Account__c loan : [
            SELECT Loan_Application__c
            FROM Loan_Account__c
            WHERE Loan_Application__c IN :approvedIds
        ]) {
            approvedIds.remove(loan.Loan_Application__c);
        }

        List<Loan_Account__c> loans = new List<Loan_Account__c>();

        // Prepare new loan accounts
        for (Loan_Application__c app : newApps) {
            if (approvedIds.contains(app.Id)) {

                loans.add(new Loan_Account__c(
                    Loan_Application__c = app.Id,
                    Outstanding__c = app.Amount__c
                ));
            }
        }

        // Insert all new loan accounts together
        if (!loans.isEmpty()) {
            insert loans;
        }
    }
}