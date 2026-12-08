public with sharing class TaskTriggerHandler {

    private static final String TASK_STATUS_COMPLETED = 'Completed';
public static void validateClosureFields(
    List<Task> newList,
    Map<Id, Task> oldMap
) {

    Set<Id> crIds = new Set<Id>();

    for(Task t : newList){

        Task oldTask = oldMap.get(t.Id);

        if(
            t.Status == 'Completed' &&
            oldTask.Status != 'Completed' &&
            t.Task_Type__c == 'Change Task' &&
            t.WhatId != null
        ){
            crIds.add(t.WhatId);
        }
    }

    if(crIds.isEmpty()){
        return;
    }

    Map<Id, ChangeRequest> crMap = new Map<Id, ChangeRequest>([
        SELECT Id,Type,
               Status,
               Close_code__c,
               Close_notes__c
        FROM ChangeRequest
        WHERE Id IN :crIds
    ]);

    for(Task t : newList){

        Task oldTask = oldMap.get(t.Id);

      /*  if(
            t.Status == 'Completed' &&
            oldTask.Status != 'Completed' &&
            t.Task_Type__c == 'Change Task'
        ){

            ChangeRequest cr = crMap.get(t.WhatId);

            if(
                cr != null &&
                cr.Status == 'Reviewed' &&
                (
                    String.isBlank(cr.Close_code__c) ||
                    String.isBlank(cr.Close_notes__c)
                )
            ){
                t.addError(
                    'Please Add Closure Code and Closure Notes on the Change Request before completing this task.'
                );
            }
        }*/
        if (
    t.Status == 'Completed' &&
    oldTask.Status != 'Completed' &&
    t.Task_Type__c == 'Change Task'
) {
    ChangeRequest cr = crMap.get(t.WhatId);

    if (cr != null) {

        Boolean isStandard =
            cr.Type == ChangeRequestTriggerHandler.getTypeStandard() &&
            t.Subject == ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_TESTING;

        Boolean isNormalOrEmergency =
            (cr.Type == ChangeRequestTriggerHandler.getTypeNormal() ||
             cr.Type == ChangeRequestTriggerHandler.getTypeEmergency()) &&
            t.Subject == ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_REVIEW;

        if (
            (isStandard || isNormalOrEmergency) &&
            (
                String.isBlank(cr.Close_code__c) ||
                String.isBlank(cr.Close_notes__c)
            )
        ) {
            t.addError(
                'Please Add Closure Code and Closure Notes on the Change Request before completing the task.'
            );
        }
    }
}
    }
}
    public static void handleAfterUpdate(List<Task> newList, Map<Id, Task> oldMap) {

                Set<Id> crIdsToEvaluate = new Set<Id>();

        Set<String> relevantSubjects = new Set<String>{
            ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_TESTING,
            ChangeRequestTriggerHandler.SUBJECT_IMPLEMENT,
            ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_REVIEW
        };

        for (Task t : newList) {
            if (t.WhatId == null) {
                continue;
            }
            if (!relevantSubjects.contains(t.Subject)) {
                continue; 
            }

            Task oldTask = oldMap.get(t.Id);
            Boolean justCompleted = (t.Status == TASK_STATUS_COMPLETED
                                      && oldTask.Status != TASK_STATUS_COMPLETED);

            if (justCompleted) {
                if (String.valueOf(t.WhatId.getSObjectType()) == 'ChangeRequest') {
                    crIdsToEvaluate.add(t.WhatId);
                }
            }
        }

        if (crIdsToEvaluate.isEmpty()) {
            return;
        }

        evaluateChangeRequests(crIdsToEvaluate);
    }


    private static void evaluateChangeRequests(Set<Id> crIds) {
        Set<Id> crIdsToReview = new Set<Id>();

        Map<Id, ChangeRequest> crMap = new Map<Id, ChangeRequest>([
            SELECT Id, Type, Status ,Close_notes__c ,Close_code__c 
            FROM ChangeRequest
            WHERE Id IN :crIds
        ]);

        if (crMap.isEmpty()) {
            return;
        }

        Map<Id, List<Task>> tasksByCrId = new Map<Id, List<Task>>();
        for (Task t : [
            SELECT Id, Subject, Status, WhatId
            FROM Task
            WHERE WhatId IN :crIds
              AND Subject IN (
                  :ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_TESTING,
                  :ChangeRequestTriggerHandler.SUBJECT_IMPLEMENT,
                  :ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_REVIEW
              )
        ]) {
            if (!tasksByCrId.containsKey(t.WhatId)) {
                tasksByCrId.put(t.WhatId, new List<Task>());
            }
            tasksByCrId.get(t.WhatId).add(t);
        }

        Set<Id> crIdsNeedingTask3 = new Set<Id>();
        Set<Id> crIdsToClose = new Set<Id>();

        for (Id crId : crIds) {
            ChangeRequest cr = crMap.get(crId);
            if (cr == null || cr.Status == 'Closed') {
                continue;             }

            List<Task> tasksForCr = tasksByCrId.get(crId);
            if (tasksForCr == null) {
                continue;
            }

            Boolean task1Done = false;
            Boolean task2Done = false;
            Boolean task3Done = false;
            Boolean task3Exists = false;

            for (Task t : tasksForCr) {
                if (t.Subject == ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_TESTING
                    && t.Status == TASK_STATUS_COMPLETED) {
                    task1Done = true;
                }
                if (t.Subject == ChangeRequestTriggerHandler.SUBJECT_IMPLEMENT
                    && t.Status == TASK_STATUS_COMPLETED) {
                    task2Done = true;
                }
                if (t.Subject == ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_REVIEW) {
                    task3Exists = true;
                    if (t.Status == TASK_STATUS_COMPLETED) {
                        task3Done = true;
                    }
                }
            }

            Boolean isStandard  = (cr.Type == ChangeRequestTriggerHandler.getTypeStandard());
            Boolean isNormal    = (cr.Type == ChangeRequestTriggerHandler.getTypeNormal());
            Boolean isEmergency = (cr.Type == ChangeRequestTriggerHandler.getTypeEmergency());

           /* if (isStandard) {
                if (task1Done && task2Done) {
                    crIdsToClose.add(crId);
                }
            } else if (isNormal || isEmergency) {*/
               /* if (task1Done && task2Done) {
                    if (!task3Exists) {
                        crIdsNeedingTask3.add(crId);
                    } else if (task3Done) {
                        crIdsToClose.add(crId);
                    }
                }*/
/*if (task1Done && task2Done) {

    if (!task3Exists) {
        crIdsNeedingTask3.add(crId);
        crIdsToReview.add(crId);
    }
    //else if (task3Done) {
   //     crIdsToClose.add(crId);
  //  }
  else if (task3Done) {

    if(
        String.isBlank(cr.Close_code__c) ||
        String.isBlank(cr.Close_notes__c)
    ){
        continue;
    }

    crIdsToClose.add(crId);
}
}
            }*/
            if (isStandard) {

    if (task1Done) {
        crIdsToClose.add(crId);
    }

} else if (isNormal || isEmergency) {

    if (task2Done) {

        if (!task3Exists) {
            crIdsNeedingTask3.add(crId);
            crIdsToReview.add(crId);
        }
        else if (task3Done) {
            crIdsToClose.add(crId);
        }
    }
}
        }
        if (!crIdsToReview.isEmpty()) {
            ChangeRequestTriggerHandler.markReviewed(crIdsToReview);
        }
        if (!crIdsNeedingTask3.isEmpty()) {
            createPostImplementationReviewTask(crIdsNeedingTask3);
        }

        if (!crIdsToClose.isEmpty()) {
            ChangeRequestTriggerHandler.closeChangeRequest(crIdsToClose);
        }
    }


    private static void createPostImplementationReviewTask(Set<Id> crIds) {
        Id changeManagersQueueId = ChangeRequestTriggerHandler.getQueueId(
            ChangeRequestTriggerHandler.CHANGE_MANAGERS_QUEUE_DEV_NAME
        );

        List<Task> tasksToInsert = new List<Task>();
        for (Id crId : crIds) {
            tasksToInsert.add(
                ChangeRequestTriggerHandler.buildTask(
                    ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_REVIEW,
                    crId,
                    changeManagersQueueId
                )
            );
        }

        if (!tasksToInsert.isEmpty()) {
            insert tasksToInsert;
        }
    }
    
}