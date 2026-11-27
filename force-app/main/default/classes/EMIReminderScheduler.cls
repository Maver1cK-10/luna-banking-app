public class EMIReminderScheduler implements Schedulable {

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new EMIReminderBatch(), 50);
    }
}