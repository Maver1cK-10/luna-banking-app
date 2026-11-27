
@IsTest
private class LunaSchedulerTest {

    @IsTest
    static void testEMIReminderScheduler() {

        Test.startTest();

        new EMIReminderScheduler().execute(null);

        Test.stopTest();

        List<AsyncApexJob> jobs = [
            SELECT Id, Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'EMIReminderBatch'
            AND JobType = 'BatchApex'
        ];

        System.assert(
            !jobs.isEmpty(),
            'EMI Reminder Batch must be submitted'
        );

        for (AsyncApexJob job : jobs) {
            System.assertEquals(
                0,
                job.NumberOfErrors,
                'EMI Reminder Batch must have no errors'
            );
        }
    }

    @IsTest
    static void testOverdueCollectionScheduler() {

        Test.startTest();

        new OverdueCollectionScheduler().execute(null);

        Test.stopTest();

        List<AsyncApexJob> jobs = [
            SELECT Id, Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'OverdueCollectionBatch'
            AND JobType = 'BatchApex'
        ];

        System.assert(
            !jobs.isEmpty(),
            'Overdue Collection Batch must be submitted'
        );

        for (AsyncApexJob job : jobs) {
            System.assertEquals(
                0,
                job.NumberOfErrors,
                'Overdue Collection Batch must have no errors'
            );
        }
    }
}
