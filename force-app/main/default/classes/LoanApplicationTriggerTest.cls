
@IsTest
private class LoanApplicationTriggerTest {

    @TestSetup
    static void setupData() {
        insert new Customer__c(
            Name = 'Loan Test Customer',
            PAN__c = 'ABCDE1234F',
            Credit_Score__c = 780
        );
    }

    private static Id getCustomerId() {
        return [SELECT Id FROM Customer__c LIMIT 1].Id;
    }

    private static Loan_Application__c makeApplication(Id customerId) {
        return new Loan_Application__c(
            Customer__c = customerId,
            Type__c = 'Personal Loan',
            Amount__c = 200000,
            Tenure__c = 12,
            Interest_Rate__c = 10,
            Status__c = 'Draft'
        );
    }

    private static void updateWithDetails(
        Loan_Application__c recordToUpdate
    ) {
        Database.SaveResult result =
            Database.update(recordToUpdate, false);

        if (!result.isSuccess()) {
            String message = '';

            for (Database.Error err : result.getErrors()) {
                message += 'Status: ' + err.getStatusCode();
                message += ' | Fields: ' + err.getFields();
                message += ' | Message: ' + err.getMessage();
            }

            System.assert(false, message);
        }
    }

    private static void assertInvalid(
        Loan_Application__c app,
        String expectedMessage
    ) {
        Database.SaveResult result =
            Database.insert(app, false);

        System.assertEquals(
            false,
            result.isSuccess(),
            'Invalid loan must be rejected'
        );

        Boolean found = false;

        for (Database.Error err : result.getErrors()) {
            if (err.getMessage().contains(expectedMessage)) {
                found = true;
            }
        }

        System.assert(
            found,
            'Expected validation error: ' + expectedMessage
        );
    }

    @IsTest
    static void testApprovedLoan() {

        Loan_Application__c app =
            makeApplication(getCustomerId());
        insert app;

        Test.startTest();

        updateWithDetails(new Loan_Application__c(
            Id = app.Id,
            Status__c = 'Approved'
        ));

        Test.stopTest();

        List<Loan_Account__c> loans = [
            SELECT Id, Outstanding__c
            FROM Loan_Account__c
            WHERE Loan_Application__c = :app.Id
        ];

        System.assertEquals(1, loans.size());
        System.assertEquals(200000, loans[0].Outstanding__c);
    }

    @IsTest
    static void testRejectedLoan() {

        Loan_Application__c app =
            makeApplication(getCustomerId());
        insert app;

        Test.startTest();

        updateWithDetails(new Loan_Application__c(
            Id = app.Id,
            Status__c = 'Rejected'
        ));

        Test.stopTest();

        Integer countLoans = [
            SELECT COUNT()
            FROM Loan_Account__c
            WHERE Loan_Application__c = :app.Id
        ];

        System.assertEquals(0, countLoans);
    }

    @IsTest
    static void testBulkApproval() {

        List<Loan_Application__c> apps =
            new List<Loan_Application__c>();

        Id customerId = getCustomerId();

        for (Integer i = 0; i < 5; i++) {
            apps.add(makeApplication(customerId));
        }

        insert apps;

        List<Loan_Application__c> updates =
            new List<Loan_Application__c>();

        Set<Id> appIds = new Set<Id>();

        for (Loan_Application__c app : apps) {
            appIds.add(app.Id);

            updates.add(new Loan_Application__c(
                Id = app.Id,
                Status__c = 'Approved'
            ));
        }

        Test.startTest();

        Database.SaveResult[] results =
            Database.update(updates, false);

        Test.stopTest();

        for (Database.SaveResult result : results) {
            System.assertEquals(
                true,
                result.isSuccess(),
                result.isSuccess()
                    ? ''
                    : result.getErrors()[0].getMessage()
            );
        }

        Integer countLoans = [
            SELECT COUNT()
            FROM Loan_Account__c
            WHERE Loan_Application__c IN :appIds
        ];

        System.assertEquals(5, countLoans);
    }

    @IsTest
    static void testNoDuplicateLoan() {

        Loan_Application__c app =
            makeApplication(getCustomerId());
        insert app;

        updateWithDetails(new Loan_Application__c(
            Id = app.Id,
            Status__c = 'Approved'
        ));

        Test.startTest();

        updateWithDetails(new Loan_Application__c(
            Id = app.Id,
            Tenure__c = 24
        ));

        Test.stopTest();

        Integer countLoans = [
            SELECT COUNT()
            FROM Loan_Account__c
            WHERE Loan_Application__c = :app.Id
        ];

        System.assertEquals(1, countLoans);
    }

    @IsTest
    static void testInvalidLoanAmount() {

        Loan_Application__c app =
            makeApplication(getCustomerId());

        app.Amount__c = 5000;

        assertInvalid(
            app,
            'Loan amount must be between'
        );
    }

    @IsTest
    static void testExcessiveLoanAmount() {

        Loan_Application__c app =
            makeApplication(getCustomerId());

        app.Amount__c = 6000000;

        assertInvalid(
            app,
            'Loan amount must be between'
        );
    }

    @IsTest
    static void testInvalidTenure() {

        Loan_Application__c app =
            makeApplication(getCustomerId());

        app.Tenure__c = 0;

        assertInvalid(
            app,
            'Loan tenure must be greater than zero'
        );
    }

    @IsTest
    static void testNegativeInterestRate() {

        Loan_Application__c app =
            makeApplication(getCustomerId());

        app.Interest_Rate__c = -1;

        assertInvalid(
            app,
            'Interest rate cannot be negative or blank'
        );
    }

    @IsTest
    static void testMissingCustomer() {

        Loan_Application__c app =
            makeApplication(null);

        Database.SaveResult result =
            Database.insert(app, false);

        System.assertEquals(
            false,
            result.isSuccess(),
            'Application without a customer must fail'
        );
    }

    private class BureauMock implements HttpCalloutMock {

        public HttpResponse respond(HttpRequest req) {

            System.assertEquals('GET', req.getMethod());

            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"score":780}');

            return response;
        }
    }

    @IsTest
    static void testUnderReviewQueueable() {

        Id customerId = getCustomerId();

        Loan_Application__c app =
            makeApplication(customerId);
        insert app;

        Test.setMock(
            HttpCalloutMock.class,
            new BureauMock()
        );

        Test.startTest();

        updateWithDetails(new Loan_Application__c(
            Id = app.Id,
            Status__c = 'Under Review'
        ));

        Test.stopTest();

        Loan_Application__c updatedApp = [
            SELECT Status__c
            FROM Loan_Application__c
            WHERE Id = :app.Id
        ];

        System.assertEquals(
            'Under Review',
            updatedApp.Status__c
        );

        Customer__c customer = [
            SELECT Credit_Score__c
            FROM Customer__c
            WHERE Id = :customerId
        ];

        System.assertEquals(
            780,
            customer.Credit_Score__c
        );
    }
}
