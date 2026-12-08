@isTest
private class TaskTriggerHandlerTest {

    private static ChangeRequest createChangeRequest(String typeValue) {
          User u = [
    SELECT Id, Email
    FROM User
    WHERE Id = :UserInfo.getUserId()
];
        ChangeRequest cr = new ChangeRequest(
            Type = typeValue,
            Subject = 'Test CR',
            Status = 'New',
            RequestedById = u.Id,
            AssignedUserId = u.Id,
             Close_code__c = 'Successful',
        Close_notes__c = 'Test closure notes'
        );
        insert cr;
        return cr;
    }

    private static Task createTask(Id whatId, String subject) {
        Task t = new Task(
            Subject = subject,
            Status = 'Not Started',
            WhatId = whatId
        );
        insert t;
        return t;
    }

    @isTest
    static void testStandardChangeRequestClosure() {

        ChangeRequest cr = createChangeRequest(
            ChangeRequestTriggerHandler.getTypeStandard()
        );

        Task testingTask = createTask(
            cr.Id,
            ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_TESTING
        );

        Task implementTask = createTask(
            cr.Id,
            ChangeRequestTriggerHandler.SUBJECT_IMPLEMENT
        );

        Test.startTest();

        testingTask.Status = 'Completed';
        update testingTask;

        implementTask.Status = 'Completed';
        update implementTask;

        Test.stopTest();

        ChangeRequest refreshedCr = [
            SELECT Id, Status
            FROM ChangeRequest
            WHERE Id = :cr.Id
        ];

        System.assertEquals(
            'Closed',
            refreshedCr.Status,
            'Standard CR should be closed after Task 1 and Task 2 are completed.'
        );
    }

    @isTest
    static void testNormalChangeRequestCreatesReviewTask() {

        ChangeRequest cr = createChangeRequest(
            ChangeRequestTriggerHandler.getTypeNormal()
        );

        Task testingTask = createTask(
            cr.Id,
            ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_TESTING
        );

        Task implementTask = createTask(
            cr.Id,
            ChangeRequestTriggerHandler.SUBJECT_IMPLEMENT
        );

        Test.startTest();

        testingTask.Status = 'Completed';
        update testingTask;

        implementTask.Status = 'Completed';
        update implementTask;

        Test.stopTest();

        List<Task> reviewTasks = [
            SELECT Id, Subject, WhatId
            FROM Task
            WHERE WhatId = :cr.Id
            AND Subject = :ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_REVIEW
        ];

        System.assertEquals(
            1,
            reviewTasks.size(),
            'Post Implementation Review task should be created.'
        );
    }

    @isTest
    static void testNormalChangeRequestClosureAfterReviewTaskComplete() {

        ChangeRequest cr = createChangeRequest(
            ChangeRequestTriggerHandler.getTypeNormal()
        );

        Task testingTask = createTask(
            cr.Id,
            ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_TESTING
        );

        Task implementTask = createTask(
            cr.Id,
            ChangeRequestTriggerHandler.SUBJECT_IMPLEMENT
        );

        Test.startTest();

        testingTask.Status = 'Completed';
        update testingTask;

        implementTask.Status = 'Completed';
        update implementTask;

        Test.stopTest();

        Task reviewTask = [
            SELECT Id, Status
            FROM Task
            WHERE WhatId = :cr.Id
            AND Subject = :ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_REVIEW
            LIMIT 1
        ];


        reviewTask.Status = 'Completed';
        update reviewTask;


        ChangeRequest refreshedCr = [
            SELECT Id, Status
            FROM ChangeRequest
            WHERE Id = :cr.Id
        ];

        System.assertEquals(
            'Closed',
            refreshedCr.Status,
            'Normal CR should close after all three tasks are completed.'
        );
    }

    @isTest
    static void testEmergencyChangeRequestClosureAfterReviewTaskComplete() {

        ChangeRequest cr = createChangeRequest(
            ChangeRequestTriggerHandler.getTypeEmergency()
        );

        Task testingTask = createTask(
            cr.Id,
            ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_TESTING
        );

        Task implementTask = createTask(
            cr.Id,
            ChangeRequestTriggerHandler.SUBJECT_IMPLEMENT
        );

        Test.startTest();

        testingTask.Status = 'Completed';
        update testingTask;

        implementTask.Status = 'Completed';
        update implementTask;

        Test.stopTest();

        Task reviewTask = [
            SELECT Id
            FROM Task
            WHERE WhatId = :cr.Id
            AND Subject = :ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_REVIEW
            LIMIT 1
        ];

        reviewTask.Status = 'Completed';

        update reviewTask;

        ChangeRequest refreshedCr = [
            SELECT Status
            FROM ChangeRequest
            WHERE Id = :cr.Id
        ];

        System.assertEquals(
            'Closed',
            refreshedCr.Status,
            'Emergency CR should close after review task completion.'
        );
    }
}