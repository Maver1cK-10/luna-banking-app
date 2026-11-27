
public class EMIReminderBatch implements Database.Batchable<SObject> {

    public Database.QueryLocator start(Database.BatchableContext bc) {

        Date reminderDate = Date.today().addDays(3);

        return Database.getQueryLocator([
            SELECT Id, Name, Amount__c, Due_Date__c,
                   Loan_Account__r.Loan_Application__r.Customer__r.Name,
                   Loan_Account__r.Loan_Application__r.Customer__r.Email__c
            FROM EMI_Schedule__c
            WHERE Due_Date__c = :reminderDate
            AND Status__c IN ('Upcoming', 'Partially Paid')
        ]);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {

        List<Messaging.SingleEmailMessage> emails =
            new List<Messaging.SingleEmailMessage>();

        for (SObject record : scope) {

            EMI_Schedule__c emi = (EMI_Schedule__c) record;

            if (emi.Loan_Account__r == null ||
                emi.Loan_Account__r.Loan_Application__r == null ||
                emi.Loan_Account__r.Loan_Application__r.Customer__r == null) {
                continue;
            }

            Customer__c customer =
                emi.Loan_Account__r.Loan_Application__r.Customer__r;

            if (String.isBlank(customer.Email__c)) {
                continue;
            }

            Messaging.SingleEmailMessage mail =
                new Messaging.SingleEmailMessage();

            mail.setToAddresses(
                new String[] { customer.Email__c }
            );

            mail.setSubject('Luna Banking - EMI Payment Reminder');

            mail.setPlainTextBody(
                'Dear ' + customer.Name + ',\n\n' +
                'Your EMI payment is due in 3 days.\n\n' +
                'EMI Number: ' + emi.Name + '\n' +
                'Amount: USD ' + emi.Amount__c + '\n' +
                'Due Date: ' + emi.Due_Date__c.format() + '\n\n' +
                'Please complete your payment on time.\n\n' +
                'Regards,\nLuna Banking Team'
            );

            emails.add(mail);
        }

        if (!emails.isEmpty()) {
            Messaging.sendEmail(emails, false);
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Luna EMI Reminder Batch Completed');
    }
}
