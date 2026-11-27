
public with sharing class EMICalendarController {

    @AuraEnabled(cacheable=true)
    public static List<EMI_Schedule__c> getEMIs(Id loanAccountId) {

        if (loanAccountId == null) {
            return new List<EMI_Schedule__c>();
        }

        return [
            SELECT Id, Name, Due_Date__c, Amount__c,
                   Principal__c, Interest__c, Status__c
            FROM EMI_Schedule__c
            WHERE Loan_Account__c = :loanAccountId
            WITH USER_MODE
            ORDER BY Due_Date__c ASC
        ];
    }
}
