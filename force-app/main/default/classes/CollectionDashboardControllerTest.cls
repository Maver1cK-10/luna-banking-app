
@IsTest
private class CollectionDashboardControllerTest {

    @TestSetup
    static void createTestData() {

        Customer__c customer = new Customer__c(
            Name = 'Collection Test Customer',
            PAN__c = 'ABCDE1234F',
            Credit_Score__c = 720
        );
        insert customer;

        Loan_Application__c application = new Loan_Application__c(
            Customer__c = customer.Id,
            Type__c = 'Personal Loan',
            Amount__c = 200000,
            Tenure__c = 12,
            Interest_Rate__c = 10,
            Status__c = 'Draft'
        );
        insert application;

        Loan_Account__c loan = new Loan_Account__c(
            Loan_Application__c = application.Id,
            Outstanding__c = 200000
        );
        insert loan;

        Collection_Case__c collectionCase = new Collection_Case__c(
            Loan_Account__c = loan.Id,
            Overdue_Amount__c = 17583.18,
            DPD__c = 45
        );
        insert collectionCase;
    }

    @IsTest
    static void testGetCollectionCases() {

        Test.startTest();

        List<Collection_Case__c> results =
            CollectionDashboardController.getCollectionCases();

        Test.stopTest();

        System.assertEquals(
            1,
            results.size(),
            'One collection case should be returned'
        );

        System.assertEquals(
            45,
            results[0].DPD__c
        );

        System.assertEquals(
            17583.18,
            results[0].Overdue_Amount__c
        );
    }

    @IsTest
    static void testRelatedLoanAccount() {

        Test.startTest();

        List<Collection_Case__c> results =
            CollectionDashboardController.getCollectionCases();

        Test.stopTest();

        System.assertNotEquals(
            null,
            results[0].Loan_Account__c
        );

        System.assertNotEquals(
            null,
            results[0].Loan_Account__r.Name
        );
    }
}
