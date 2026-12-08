public with sharing class TaskAssignmentController {

    public class OptionWrapper {
        @AuraEnabled public String label;
        @AuraEnabled public String value;

        public OptionWrapper(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<OptionWrapper> getTaskQueues() {
        List<OptionWrapper> results = new List<OptionWrapper>();

        for (QueueSobject qs : [
            SELECT QueueId, Queue.Name
            FROM QueueSobject
            WHERE SobjectType = 'Task'
        ]) {
            results.add(new OptionWrapper(qs.Queue.Name, String.valueOf(qs.QueueId)));
        }

        return results;
    }

    @AuraEnabled(cacheable=true)
    public static Id getTaskQueueFromRecord(Id taskId) {
        if (taskId == null) return null;

        Task t = [
            SELECT Id, OwnerId, Owner.Type
            FROM Task
            WHERE Id = :taskId
            LIMIT 1
        ];

        if (t.OwnerId != null && String.valueOf(t.OwnerId).startsWith('00G')) {
            return t.OwnerId;
        }

        return null;
    }

    @AuraEnabled(cacheable=true)
    public static List<OptionWrapper> getActiveUsersByQueue(Id queueId) {
        List<OptionWrapper> results = new List<OptionWrapper>();
        if (queueId == null) return results;

        Set<Id> userIds = new Set<Id>();

        for (GroupMember gm : [
            SELECT UserOrGroupId
            FROM GroupMember
            WHERE GroupId = :queueId
        ]) {
            if (String.valueOf(gm.UserOrGroupId).startsWith('005')) {
                userIds.add(gm.UserOrGroupId);
            }
        }

        if (userIds.isEmpty()) {
            return results;
        }

        for (User u : [
            SELECT Id, Name
            FROM User
            WHERE IsActive = true
            AND Id IN :userIds
            ORDER BY Name
        ]) {
            results.add(new OptionWrapper(u.Name, String.valueOf(u.Id)));
        }

        return results;
    }

    @AuraEnabled
    public static void updateTaskOwner(Id taskId, Id ownerId) {
        if (taskId == null || ownerId == null) {
            throw new AuraHandledException('Task Id and Owner Id are required.');
        }

        Task t = [
            SELECT Id, OwnerId
            FROM Task
            WHERE Id = :taskId
            LIMIT 1
        ];

        t.OwnerId = ownerId;
        update t;
    }
}