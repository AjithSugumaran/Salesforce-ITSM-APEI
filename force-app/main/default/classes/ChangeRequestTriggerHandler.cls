public with sharing class ChangeRequestTriggerHandler {

    private static final String STATUS_IMPLEMENTED = 'Implementing';
    private static final String STATUS_CLOSED      = 'Closed';
    private static final String STATUS_REVIEWED = 'Reviewed';


    private static final String TYPE_NORMAL    = 'Normal';
    private static final String TYPE_EMERGENCY = 'Emergency';
    private static final String TYPE_STANDARD  = 'Standard';

    public static final String SUBJECT_POST_IMPL_TESTING = 'Post Implementation Testing';
    public static final String SUBJECT_IMPLEMENT         = 'Implement';
    public static final String SUBJECT_POST_IMPL_REVIEW  = 'Post Implementation Review';

    public static final String CHANGE_MANAGERS_QUEUE_DEV_NAME = 'Change_Managers_Group';
    public static String getStatusReviewed() {
        return STATUS_REVIEWED;
    }
    public static void handleAfterUpdate(
        List<ChangeRequest> newList,
        Map<Id, ChangeRequest> oldMap
    ) {

        Set<Id> crIdsMovingToImplemented = new Set<Id>();

        for (ChangeRequest cr : newList) {

            ChangeRequest oldCr = oldMap.get(cr.Id);

            if (
                cr.Status == STATUS_IMPLEMENTED &&
                oldCr.Status != STATUS_IMPLEMENTED
            ) {
                crIdsMovingToImplemented.add(cr.Id);
            }
        }

        if (crIdsMovingToImplemented.isEmpty()) {
            return;
        }

        createInitialChangeTasks(crIdsMovingToImplemented);
    }

    private static void createInitialChangeTasks(Set<Id> crIds) {

        Set<Id> crIdsThatAlreadyHaveTasks = new Set<Id>();

        for (
            Task t : [
                SELECT WhatId
                FROM Task
                WHERE WhatId IN :crIds
                AND Subject IN (
                    :SUBJECT_POST_IMPL_TESTING,
                    :SUBJECT_IMPLEMENT
                )
            ]
        ) {
            crIdsThatAlreadyHaveTasks.add(t.WhatId);
        }

        Map<Id, ChangeRequest> crMap = new Map<Id, ChangeRequest>(
            [
                SELECT
                    Id,
                    AssignedGroupId,
                    AssignedGroup.Type,
                    AssignedUserId
                FROM ChangeRequest
                WHERE Id IN :crIds
            ]
        );

        List<Task> tasksToInsert = new List<Task>();

        for (ChangeRequest cr : crMap.values()) {

            if (crIdsThatAlreadyHaveTasks.contains(cr.Id)) {
                continue;
            }

            Id ownerId;

            // Use Queue if Assigned Group is a Queue
            if (
                cr.AssignedGroupId != null &&
                cr.AssignedGroup != null &&
                cr.AssignedGroup.Type == 'Queue'
            ) {
                ownerId = cr.AssignedGroupId;
            }
            // Otherwise use Assigned User
            else if (cr.AssignedUserId != null) {
                ownerId = cr.AssignedUserId;
            }
            // No valid owner
            else {
                System.debug(
                    'Skipping task creation for CR ' +
                    cr.Id +
                    ' because no valid owner was found.'
                );
                continue;
            }

            tasksToInsert.add(
                buildTask(
                    SUBJECT_POST_IMPL_TESTING,
                    cr.Id,
                    ownerId
                )
            );

            tasksToInsert.add(
                buildTask(
                    SUBJECT_IMPLEMENT,
                    cr.Id,
                    ownerId
                )
            );
        }

        if (!tasksToInsert.isEmpty()) {
            insert tasksToInsert;
        }
    }

    public static Task buildTask(
        String subject,
        Id whatId,
        Id ownerId
    ) {

        Task t = new Task();
        t.Subject = subject;
        t.WhatId  = whatId;
        t.OwnerId = ownerId;
        t.Status  = 'Open';
        t.Task_Type__c = 'Change Task';

        return t;
    }

    public static Id getQueueId(String queueDevName) {

        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = :queueDevName
            AND Type = 'Queue'
            LIMIT 1
        ];

        if (queues.isEmpty()) {
            throw new ChangeRequestTriggerException(
                'Queue not found for Developer Name: '
                + queueDevName
                + '. Verify the Queue exists and the API name matches.'
            );
        }

        return queues[0].Id;
    }

    public static void closeChangeRequest(Set<Id> crIds) {

        if (crIds.isEmpty()) {
            return;
        }

        List<ChangeRequest> crsToClose = new List<ChangeRequest>();

        for (Id crId : crIds) {
            crsToClose.add(
                new ChangeRequest(
                    Id = crId,
                    Status = STATUS_CLOSED,
                    Closed_Date__c = System.today(),
                    Closed_By__c = UserInfo.getUserId(),
                    Actual_end_date__c = System.now()
                )
            );
        }

        update crsToClose;
    }

    public static String getTypeNormal() {
        return TYPE_NORMAL;
    }

    public static String getTypeEmergency() {
        return TYPE_EMERGENCY;
    }

    public static String getTypeStandard() {
        return TYPE_STANDARD;
    }

    public class ChangeRequestTriggerException extends Exception {
    }
    public static void markReviewed(Set<Id> crIds) {

    if (crIds.isEmpty()) {
        return;
    }

    List<ChangeRequest> crsToUpdate = new List<ChangeRequest>();

    for (Id crId : crIds) {
        crsToUpdate.add(
            new ChangeRequest(
                Id = crId,
                Status = STATUS_REVIEWED
            )
        );
    }

    update crsToUpdate;
}
}