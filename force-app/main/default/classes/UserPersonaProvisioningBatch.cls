public class UserPersonaProvisioningBatch implements Database.Batchable<Id>, Database.Stateful {

    private final List<Id> userIds;
    private final Boolean removeExistingAssignments;

    private Integer usersProcessed = 0;

    public UserPersonaProvisioningBatch(List<Id> userIds, Boolean removeExistingAssignments) {
        this.userIds = userIds;
        this.removeExistingAssignments = removeExistingAssignments;
    }

    public Iterable<Id> start(Database.BatchableContext bc) {
        return userIds;
    }

    public void execute(Database.BatchableContext bc, List<Id> scope) {
        List<User> users = [
            SELECT Id, ProfileId
            FROM User
            WHERE Id IN :scope
        ];

        if (users.isEmpty()) {
            return;
        }

        if (removeExistingAssignments) {
            UserPersonaProvisioningHandler.removeOldAssignments(users);
        }

        UserPersonaProvisioningHandler.provisionUsersByProfile(users);
        usersProcessed += users.size();
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(LoggingLevel.INFO, 'UserPersonaProvisioningBatch complete. Users processed: ' + usersProcessed);
    }
}