
@IsTest
private class EMIReminderBatchTest {

    @TestSetup
    static void setupData() {

        Customer__c customer = new Customer__c(
            Name = 'Reminder Test Customer',
            PAN__c = 'ABCDE1234F',
            Email__c = 'reminder@example.com',
            Credit_Score__c = 780
        );
        insert customer;

        Loan_Application__c app = new Loan_Application__c(
            Customer__c = customer.Id,
            Type__c = 'Personal Loan',
            Amount__c = 200000,
            Tenure__c = 12,
            Interest_Rate__c = 10,
            Status__c = 'Draft'
        );
        insert app;

        Loan_Account__c loan = new Loan_Account__c(
            Loan_Application__c = app.Id,
            Outstanding__c = 200000
        );
        insert loan;

        EMI_Schedule__c emi = new EMI_Schedule__c(
            Loan_Account__c = loan.Id,
            Due_Date__c = Date.today().addDays(3),
            Amount__c = 1234.56,
            Principal__c = 1100,
            Interest__c = 134.56,
            Status__c = 'Upcoming'
        );
        insert emi;
    }

    private static EMI_Schedule__c getTestEMI() {

        Date reminderDate = Date.today().addDays(3);

        return [
            SELECT Id, Name, Amount__c, Due_Date__c,
                   Loan_Account__r.Loan_Application__r.Customer__r.Name,
                   Loan_Account__r.Loan_Application__r.Customer__r.Email__c
            FROM EMI_Schedule__c
            WHERE Amount__c = 1234.56
            AND Due_Date__c = :reminderDate
            LIMIT 1
        ];
    }

    @IsTest
    static void testEmailReminder() {

        EMI_Schedule__c emi = getTestEMI();

        Test.startTest();

        new EMIReminderBatch().execute(
            null,
            new List<SObject>{emi}
        );

        Integer emailCount = Limits.getEmailInvocations();

        Test.stopTest();

        System.assertEquals(
            1,
            emailCount,
            'One email send operation should occur'
        );
    }

    @IsTest
    static void testMissingEmail() {

        Customer__c customer = [
            SELECT Id
            FROM Customer__c
            LIMIT 1
        ];

        update new Customer__c(
            Id = customer.Id,
            Email__c = null
        );

        EMI_Schedule__c emi = getTestEMI();

        Test.startTest();

        new EMIReminderBatch().execute(
            null,
            new List<SObject>{emi}
        );

        Integer emailCount = Limits.getEmailInvocations();

        Test.stopTest();

        System.assertEquals(
            0,
            emailCount,
            'No email should be sent without an address'
        );
    }

    @IsTest
    static void testBatchExecution() {

        Test.startTest();

        Id jobId = Database.executeBatch(
            new EMIReminderBatch(),
            200
        );

        Test.stopTest();

        AsyncApexJob job = [
            SELECT Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE Id = :jobId
        ];

        System.assertEquals(
            'Completed',
            job.Status
        );

        System.assertEquals(
            0,
            job.NumberOfErrors
        );
    }
}
