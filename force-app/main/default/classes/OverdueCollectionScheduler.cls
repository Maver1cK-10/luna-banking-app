public class OverdueCollectionScheduler implements Schedulable {

    public void execute(SchedulableContext sc) {

        Database.executeBatch(
            new OverdueCollectionBatch(),
            50
        );

    }
}