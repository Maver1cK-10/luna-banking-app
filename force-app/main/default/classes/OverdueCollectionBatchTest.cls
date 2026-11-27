
@IsTest
private class OverdueCollectionBatchTest {

    @TestSetup
    static void setupData() {

        Customer__c customer = new Customer__c(
            Name = 'Batch Test Customer',
            PAN__c = 'ABCDE1234F',
            Credit_Score__c = 780
        );
        insert customer;

        List<Loan_Application__c> apps =
            new List<Loan_Application__c>();

        for (Integer i = 1; i <= 3; i++) {
            apps.add(new Loan_Application__c(
                Customer__c = customer.Id,
                Type__c = 'Personal Loan',
                Amount__c = i * 100000,
                Tenure__c = 12,
                Interest_Rate__c = 10,
                Status__c = 'Draft'
            ));
        }
        insert apps;

        List<Loan_Account__c> loans =
            new List<Loan_Account__c>();

        for (Integer i = 0; i < 3; i++) {
            loans.add(new Loan_Account__c(
                Loan_Application__c = apps[i].Id,
                Outstanding__c = (i + 1) * 100000
            ));
        }
        insert loans;

        insert new List<EMI_Schedule__c>{
            new EMI_Schedule__c(
                Loan_Account__c = loans[0].Id,
                Due_Date__c = Date.today().addDays(-45),
                Amount__c = 1000,
                Principal__c = 900,
                Interest__c = 100,
                Status__c = 'Upcoming'
            ),
            new EMI_Schedule__c(
                Loan_Account__c = loans[1].Id,
                Due_Date__c = Date.today().addDays(-120),
                Amount__c = 2000,
                Principal__c = 1800,
                Interest__c = 200,
                Status__c = 'Upcoming'
            ),
            new EMI_Schedule__c(
                Loan_Account__c = loans[2].Id,
                Due_Date__c = Date.today().addDays(30),
                Amount__c = 1500,
                Principal__c = 1300,
                Interest__c = 200,
                Status__c = 'Upcoming'
            )
        };

        insert new Collection_Case__c(
            Loan_Account__c = loans[0].Id,
            Overdue_Amount__c = 0,
            DPD__c = 0
        );
    }

    @IsTest
    static void testOverdueCollectionBatch() {

        Date date45 = Date.today().addDays(-45);
        Date date120 = Date.today().addDays(-120);
        Date dateFuture = Date.today().addDays(30);

        Id standardLoanId;
        Id npaLoanId;
        Id futureLoanId;

        for (EMI_Schedule__c emi : [
            SELECT Id, Loan_Account__c,
                   Due_Date__c, Amount__c
            FROM EMI_Schedule__c
            WHERE Amount__c IN (1000, 2000, 1500)
        ]) {
            if (emi.Due_Date__c == date45 &&
                emi.Amount__c == 1000) {
                standardLoanId = emi.Loan_Account__c;
            }

            if (emi.Due_Date__c == date120 &&
                emi.Amount__c == 2000) {
                npaLoanId = emi.Loan_Account__c;
            }

            if (emi.Due_Date__c == dateFuture &&
                emi.Amount__c == 1500) {
                futureLoanId = emi.Loan_Account__c;
            }
        }

        System.assertNotEquals(
            null, standardLoanId,
            '45-day overdue EMI not found'
        );
        System.assertNotEquals(
            null, npaLoanId,
            '120-day overdue EMI not found'
        );
        System.assertNotEquals(
            null, futureLoanId,
            'Future EMI not found'
        );

        Test.startTest();

        Id jobId = Database.executeBatch(
            new OverdueCollectionBatch(),
            200
        );

        Test.stopTest();

        AsyncApexJob job = [
            SELECT Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE Id = :jobId
        ];

        System.assertEquals('Completed', job.Status);
        System.assertEquals(0, job.NumberOfErrors);

        Map<Id, Loan_Account__c> loanMap =
            new Map<Id, Loan_Account__c>([
                SELECT Id, Is_NPA__c, NPA_Category__c
                FROM Loan_Account__c
                WHERE Id IN :new Set<Id>{
                    standardLoanId,
                    npaLoanId,
                    futureLoanId
                }
            ]);

        System.assertEquals(
            false,
            loanMap.get(standardLoanId).Is_NPA__c
        );
        System.assertEquals(
            'Standard',
            loanMap.get(standardLoanId).NPA_Category__c
        );

        System.assertEquals(
            true,
            loanMap.get(npaLoanId).Is_NPA__c
        );
        System.assertEquals(
            'Sub-Standard',
            loanMap.get(npaLoanId).NPA_Category__c
        );

        System.assertEquals(
            false,
            loanMap.get(futureLoanId).Is_NPA__c
        );
        System.assertEquals(
            'Standard',
            loanMap.get(futureLoanId).NPA_Category__c
        );

        Map<Id, EMI_Schedule__c> emiMap =
            new Map<Id, EMI_Schedule__c>();

        for (EMI_Schedule__c emi : [
            SELECT Id, Loan_Account__c,
                   Due_Date__c, Amount__c, Status__c
            FROM EMI_Schedule__c
            WHERE Amount__c IN (1000, 2000, 1500)
        ]) {
            if (
                (emi.Due_Date__c == date45 &&
                 emi.Amount__c == 1000) ||
                (emi.Due_Date__c == date120 &&
                 emi.Amount__c == 2000) ||
                (emi.Due_Date__c == dateFuture &&
                 emi.Amount__c == 1500)
            ) {
                emiMap.put(emi.Loan_Account__c, emi);
            }
        }

        System.assertEquals(
            'Overdue',
            emiMap.get(standardLoanId).Status__c
        );
        System.assertEquals(
            'Overdue',
            emiMap.get(npaLoanId).Status__c
        );
        System.assertEquals(
            'Upcoming',
            emiMap.get(futureLoanId).Status__c
        );

        Map<Id, Collection_Case__c> caseMap =
            new Map<Id, Collection_Case__c>();

        for (Collection_Case__c c : [
            SELECT Id, Loan_Account__c,
                   Overdue_Amount__c, DPD__c
            FROM Collection_Case__c
            WHERE Loan_Account__c IN :new Set<Id>{
                standardLoanId,
                npaLoanId,
                futureLoanId
            }
        ]) {
            caseMap.put(c.Loan_Account__c, c);
        }

        System.assertEquals(
            2,
            caseMap.size(),
            'Two loans should have collection cases'
        );

        System.assertEquals(
            1000,
            caseMap.get(standardLoanId).Overdue_Amount__c
        );
        System.assertEquals(
            45,
            caseMap.get(standardLoanId).DPD__c
        );

        System.assertEquals(
            2000,
            caseMap.get(npaLoanId).Overdue_Amount__c
        );
        System.assertEquals(
            120,
            caseMap.get(npaLoanId).DPD__c
        );

        System.assertEquals(
            false,
            caseMap.containsKey(futureLoanId)
        );
    }
}
