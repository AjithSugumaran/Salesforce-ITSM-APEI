public class UserContactLinkQueueable implements Queueable {

    private final Map<Id, Id> userIdToContactId;

    public UserContactLinkQueueable(Map<Id, Id> userIdToContactId) {
        this.userIdToContactId = userIdToContactId;
    }

    public void execute(QueueableContext qc) {
        linkContactsSync();
    }

   
    public void linkContactsSync() {
        if (userIdToContactId == null || userIdToContactId.isEmpty()) {
            return;
        }

        List<User> usersToUpdate = new List<User>();  for (Id userId : userIdToContactId.keySet()) { usersToUpdate.add(new User(Id = userId, ContactId = userIdToContactId.get(userId)));
        }

        Database.SaveResult[] results = Database.update(usersToUpdate, false);  for (Integer i = 0; i < results.size(); i++) { if (!results[i].isSuccess()) {
                System.debug(
                    LoggingLevel.ERROR,
                    'Failed to link ContactId for user ' + usersToUpdate[i].Id + ': ' + results[i].getErrors()
                );
            }
        }
    }
}