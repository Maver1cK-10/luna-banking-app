
@IsTest
private class CreditBureauReviewJobTest {

    private class BureauMock implements HttpCalloutMock {

        private Integer statusCode;

        BureauMock(Integer code) {
            statusCode = code;
        }

        public HttpResponse respond(HttpRequest req) {

            System.assertEquals('GET', req.getMethod());

            System.assertEquals(
                'callout:Luna_Credit_Bureau/get',
                req.getEndpoint()
            );

            HttpResponse response = new HttpResponse();

            response.setStatusCode(statusCode);
            response.setBody('{"score":780}');

            return response;
        }
    }

    private static Loan_Application__c createApplication() {

        Customer__c customer = new Customer__c(
            Name = 'Credit Bureau Test Customer',
            PAN__c = 'ABCDE1234F',
            Credit_Score__c = 650
        );
        insert customer;

        Loan_Application__c app = new Loan_Application__c(
            Customer__c = customer.Id,
            Type__c = 'Personal Loan',
            Amount__c = 600000,
            Tenure__c = 12,
            Interest_Rate__c = 10,
            Status__c = 'Under Review'
        );

        insert app;

        return app;
    }

    @IsTest
    static void testSuccessfulCallout() {

        Loan_Application__c app = createApplication();

        Test.setMock(
            HttpCalloutMock.class,
            new BureauMock(200)
        );

        Test.startTest();

        System.enqueueJob(
            new CreditBureauReviewJob(
                new Set<Id>{ app.Id }
            )
        );

        Test.stopTest();

        Customer__c customer = [
            SELECT Credit_Score__c
            FROM Customer__c
            WHERE Id = :app.Customer__c
        ];

        System.assertEquals(
            780,
            customer.Credit_Score__c,
            'Credit score must update to 780'
        );
    }

    @IsTest
    static void testFailedCallout() {

        Loan_Application__c app = createApplication();

        Test.setMock(
            HttpCalloutMock.class,
            new BureauMock(500)
        );

        Boolean exceptionCaught = false;

        Test.startTest();

        try {
            new CreditBureauReviewJob(
                new Set<Id>{ app.Id }
            ).execute(null);

        } catch (CalloutException e) {

            exceptionCaught = true;

            System.assert(
                e.getMessage().contains('500'),
                'Exception must contain HTTP 500'
            );
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionCaught,
            'HTTP failure must throw CalloutException'
        );
    }

    @IsTest
    static void testEmptyApplications() {

        Test.startTest();

        new CreditBureauReviewJob(
            new Set<Id>()
        ).execute(null);

        Test.stopTest();

        System.assertEquals(
            0,
            Limits.getCallouts(),
            'No callout should occur'
        );
    }
}
