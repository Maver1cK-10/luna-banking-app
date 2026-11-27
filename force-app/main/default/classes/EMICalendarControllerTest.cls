@IsTest
private class EMICalendarControllerTest {

    @TestSetup
    static void createData() {

        Customer__c customer = new Customer__c(
            Name = 'Test EMI Customer',
            PAN__c = 'ABCDE1234F',
            Credit_Score__c = 780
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

        List<EMI_Schedule__c> emiList =
            new List<EMI_Schedule__c>();

        for (Integer i = 1; i <= 3; i++) {
            emiList.add(new EMI_Schedule__c(
                Loan_Account__c = loan.Id,
                Due_Date__c = Date.today().addMonths(i),
                Amount__c = 17583.18,
                Principal__c = 16000,
                Interest__c = 1583.18,
                Status__c = 'Upcoming'
            ));
        }

        insert emiList;
    }

    @IsTest
    static void testGetEMIs() {

        Loan_Account__c loan = [
            SELECT Id
            FROM Loan_Account__c
            LIMIT 1
        ];

        Test.startTest();

        List<EMI_Schedule__c> result =
            EMICalendarController.getEMIs(loan.Id);

        Test.stopTest();

        System.assertEquals(
            3,
            result.size(),
            'The controller should return 3 EMIs'
        );

        System.assertEquals(
            'Upcoming',
            result[0].Status__c
        );

        System.assert(
            result[0].Due_Date__c <= result[1].Due_Date__c,
            'EMIs should be ordered by due date'
        );
    }

    @IsTest
    static void testNullLoanId() {

        Test.startTest();

        List<EMI_Schedule__c> result =
            EMICalendarController.getEMIs(null);

        Test.stopTest();

        System.assertEquals(
            0,
            result.size(),
            'Null loan ID must return no EMIs'
        );
    }
}
