
@IsTest
private class EMIGeneratorTest {

    @TestSetup
    static void setupData() {
        insert new Customer__c(
            Name = 'EMI Generator Test Customer',
            PAN__c = 'ABCDE1234F',
            Credit_Score__c = 780
        );
    }

    private static Loan_Account__c createLoan(Decimal rate) {

        Customer__c customer = [
            SELECT Id FROM Customer__c LIMIT 1
        ];

        Loan_Application__c app = new Loan_Application__c(
            Customer__c = customer.Id,
            Type__c = 'Personal Loan',
            Amount__c = 200000,
            Tenure__c = 12,
            Interest_Rate__c = rate,
            Status__c = 'Draft'
        );
        insert app;

        Loan_Account__c loan = new Loan_Account__c(
            Loan_Application__c = app.Id,
            Outstanding__c = 200000
        );
        insert loan;

        return loan;
    }

    @IsTest
    static void testGenerateEMIs() {

        Loan_Account__c loan = createLoan(10);

        Date disbursementDate = Date.today();

        Test.startTest();

        update new Loan_Account__c(
            Id = loan.Id,
            Disbursement_Date__c = disbursementDate
        );

        Test.stopTest();

        List<EMI_Schedule__c> emis = [
            SELECT Due_Date__c, Amount__c,
                   Principal__c, Interest__c, Status__c
            FROM EMI_Schedule__c
            WHERE Loan_Account__c = :loan.Id
            ORDER BY Due_Date__c
        ];

        System.assertEquals(
            12, emis.size(),
            '12 EMI records should be generated'
        );

        System.assertEquals(
            disbursementDate.addMonths(1),
            emis[0].Due_Date__c
        );

        System.assertEquals(
            disbursementDate.addMonths(12),
            emis[11].Due_Date__c
        );

        Decimal totalPrincipal = 0;
        Decimal totalInterest = 0;

        for (EMI_Schedule__c emi : emis) {

            System.assertEquals(
                'Upcoming', emi.Status__c
            );

            System.assertEquals(
                emi.Principal__c + emi.Interest__c,
                emi.Amount__c
            );

            totalPrincipal += emi.Principal__c;
            totalInterest += emi.Interest__c;
        }

        System.assertEquals(
            200000, totalPrincipal,
            'Total principal should equal loan amount'
        );

        System.assert(
            totalInterest > 0,
            'Interest should be positive'
        );
    }

    @IsTest
    static void testZeroInterestLoan() {

        Loan_Account__c loan = createLoan(0);

        Test.startTest();

        update new Loan_Account__c(
            Id = loan.Id,
            Disbursement_Date__c = Date.today()
        );

        Test.stopTest();

        List<EMI_Schedule__c> emis = [
            SELECT Amount__c, Principal__c, Interest__c
            FROM EMI_Schedule__c
            WHERE Loan_Account__c = :loan.Id
        ];

        System.assertEquals(12, emis.size());

        Decimal totalPrincipal = 0;

        for (EMI_Schedule__c emi : emis) {

            System.assertEquals(0, emi.Interest__c);

            System.assertEquals(
                emi.Principal__c,
                emi.Amount__c
            );

            totalPrincipal += emi.Principal__c;
        }

        System.assertEquals(
            200000, totalPrincipal
        );
    }

    @IsTest
    static void testNoDuplicateEMIs() {

        Loan_Account__c loan = createLoan(10);

        Date disbursementDate = Date.today();

        update new Loan_Account__c(
            Id = loan.Id,
            Disbursement_Date__c = disbursementDate
        );

        Integer beforeCount = [
            SELECT COUNT()
            FROM EMI_Schedule__c
            WHERE Loan_Account__c = :loan.Id
        ];

        System.assertEquals(12, beforeCount);

        Loan_Account__c newLoan = new Loan_Account__c(
            Id = loan.Id,
            Disbursement_Date__c = disbursementDate
        );

        Loan_Account__c oldLoan = new Loan_Account__c(
            Id = loan.Id
        );

        Test.startTest();

        EMIGenerator.generateEMIs(
            new List<Loan_Account__c>{ newLoan },
            new Map<Id, Loan_Account__c>{
                loan.Id => oldLoan
            }
        );

        Test.stopTest();

        Integer afterCount = [
            SELECT COUNT()
            FROM EMI_Schedule__c
            WHERE Loan_Account__c = :loan.Id
        ];

        System.assertEquals(
            12, afterCount,
            'Duplicate EMIs must not be created'
        );
    }

    @IsTest
    static void testNoDisbursementTransition() {

        Loan_Account__c loan = createLoan(10);

        Loan_Account__c newLoan = new Loan_Account__c(
            Id = loan.Id
        );

        Loan_Account__c oldLoan = new Loan_Account__c(
            Id = loan.Id
        );

        Test.startTest();

        EMIGenerator.generateEMIs(
            new List<Loan_Account__c>{ newLoan },
            new Map<Id, Loan_Account__c>{
                loan.Id => oldLoan
            }
        );

        Test.stopTest();

        Integer emiCount = [
            SELECT COUNT()
            FROM EMI_Schedule__c
            WHERE Loan_Account__c = :loan.Id
        ];

        System.assertEquals(
            0, emiCount,
            'No EMIs should be generated before disbursement'
        );
    }
}
