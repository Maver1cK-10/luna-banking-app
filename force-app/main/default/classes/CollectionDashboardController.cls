
public with sharing class CollectionDashboardController {

    @AuraEnabled(cacheable=true)
    public static List<Collection_Case__c> getCollectionCases() {
        return [
            SELECT Id, Name, Loan_Account__c,
                   Loan_Account__r.Name,
                   Overdue_Amount__c, DPD__c
            FROM Collection_Case__c
            WITH USER_MODE
            ORDER BY DPD__c DESC NULLS LAST
            LIMIT 200
        ];
    }
}
