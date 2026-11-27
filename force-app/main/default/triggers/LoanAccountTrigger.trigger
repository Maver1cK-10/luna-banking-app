trigger LoanAccountTrigger on Loan_Account__c (after update) {

    EMIGenerator.generateEMIs(
        Trigger.new,
        Trigger.oldMap
    );

}