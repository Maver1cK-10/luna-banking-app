global with sharing class LunaCBSService {

    webservice static String getLoanStatus(String loanNumber) {

        List<Loan_Account__c> loans = [
            SELECT Id, Name, Disbursement_Date__c
            FROM Loan_Account__c
            WHERE Name = :loanNumber
            LIMIT 1
        ];

        if (loans.isEmpty()) {
            return 'LOAN_NOT_FOUND';
        }

        if (loans[0].Disbursement_Date__c != null) {
            return 'DISBURSED';
        }

        return 'PENDING_DISBURSEMENT';
    }
}