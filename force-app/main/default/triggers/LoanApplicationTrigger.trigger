trigger LoanApplicationTrigger on Loan_Application__c
(before insert, after update) {

    if (Trigger.isBefore && Trigger.isInsert) {

        for (Loan_Application__c app : Trigger.new) {

            if (app.Amount__c == null ||
                app.Amount__c < 10000 ||
                app.Amount__c > 5000000) {

                app.Amount__c.addError(
                    'Loan amount must be between 10000 and 5000000.'
                );
            }

            if (app.Tenure__c == null ||
                app.Tenure__c <= 0) {

                app.Tenure__c.addError(
                    'Loan tenure must be greater than zero.'
                );
            }

            if (app.Interest_Rate__c == null ||
                app.Interest_Rate__c < 0) {

                app.Interest_Rate__c.addError(
                    'Interest rate cannot be negative or blank.'
                );
            }

            if (app.Customer__c == null) {

                app.Customer__c.addError(
                    'Select a customer before applying.'
                );
            }
        }
    }

    if (Trigger.isAfter && Trigger.isUpdate) {

        LoanApplicationHandler.createLoanAccounts(
            Trigger.new,
            Trigger.oldMap
        );

        Set<Id> reviewIds = new Set<Id>();

        for (Loan_Application__c app : Trigger.new) {

            if (app.Status__c == 'Under Review' &&
                Trigger.oldMap.get(app.Id).Status__c != 'Under Review' &&
                app.Customer__c != null) {

                reviewIds.add(app.Id);
            }
        }

        if (!reviewIds.isEmpty()) {

            System.enqueueJob(
                new CreditBureauReviewJob(reviewIds)
            );
        }
    }
}