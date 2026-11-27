public class CreditBureauReviewJob
    implements Queueable, Database.AllowsCallouts {

    private Set<Id> applicationIds;

    public CreditBureauReviewJob(Set<Id> ids) {
        applicationIds = ids;
    }

    public void execute(QueueableContext context) {

        List<Loan_Application__c> applications = [
            SELECT Id, Customer__c
            FROM Loan_Application__c
            WHERE Id IN :applicationIds
            AND Status__c = 'Under Review'
            AND Customer__c != null
        ];

        if (applications.isEmpty()) return;

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Luna_Credit_Bureau/get');
        req.setMethod('GET');
        req.setTimeout(20000);

        HttpResponse res = new Http().send(req);

        if (res.getStatusCode() != 200) {
            throw new CalloutException(
                'Credit bureau REST call failed: ' +
                res.getStatusCode()
            );
        }

        // DEMO ONLY: fictional credit bureau score
        Decimal simulatedScore = 780;

        Map<Id, Customer__c> customers =
            new Map<Id, Customer__c>();

        for (Loan_Application__c app : applications) {
            customers.put(
                app.Customer__c,
                new Customer__c(
                    Id = app.Customer__c,
                    Credit_Score__c = simulatedScore
                )
            );
        }

        if (!customers.isEmpty()) {
            update customers.values();
        }

        System.debug(
            'Luna simulated credit score updated: ' +
            simulatedScore
        );
    }
}