@IsTest
private class ChangeRequestTriggerHandlerTest {

    @TestSetup
    static void setupData() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Group q = new Group(
            Name = 'Change Managers Queue',
            DeveloperName = 'Change_Managers_Groupssss',
            Type = 'Queue'
        );
        insert q;
    }

    @IsTest
    static void testBuildTask() {

        Task t = ChangeRequestTriggerHandler.buildTask(
            'Implement',
            '500000000000001',
            UserInfo.getUserId()
        );

        System.assertEquals('Implement', t.Subject);
        System.assertEquals('Open', t.Status);
        System.assertEquals('Change Task', t.Task_Type__c);
        System.assertEquals(UserInfo.getUserId(), t.OwnerId);
    }

    @IsTest
    static void testGetQueueId() {

        Group queue = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = 'Change_Managers_Group'
            LIMIT 1
        ];

        Id queueId =
            ChangeRequestTriggerHandler.getQueueId(
                'Change_Managers_Group'
            );

        System.assertEquals(queue.Id, queueId);
    }

    @IsTest
    static void testGetQueueIdException() {

        try {
            ChangeRequestTriggerHandler.getQueueId(
                'Queue_Does_Not_Exist'
            );

            System.assert(false,
                'Expected exception was not thrown');
        }
        catch (
            ChangeRequestTriggerHandler.ChangeRequestTriggerException ex
        ) {

            System.assert(
                ex.getMessage().contains('Queue not found')
            );
        }
    }

    @IsTest
    static void testCloseChangeRequest() {

       User u = [
    SELECT Id, Email
    FROM User
    WHERE Id = :UserInfo.getUserId()
];

ChangeRequest cr = new ChangeRequest(
    Subject = 'Test CR',
    Status = 'New',
    RequestedById = u.Id,
    AssignedUserId = u.Id
);

insert cr;

        Test.startTest();

        ChangeRequestTriggerHandler.closeChangeRequest(
            new Set<Id>{ cr.Id }
        );

        Test.stopTest();

        ChangeRequest updatedCr = [
            SELECT Status
            FROM ChangeRequest
            WHERE Id = :cr.Id
        ];

        System.assertEquals(
            'Closed',
            updatedCr.Status
        );
    }

    @IsTest
    static void testGetterMethods() {

        System.assertEquals(
            'Normal',
            ChangeRequestTriggerHandler.getTypeNormal()
        );

        System.assertEquals(
            'Emergency',
            ChangeRequestTriggerHandler.getTypeEmergency()
        );

        System.assertEquals(
            'Standard',
            ChangeRequestTriggerHandler.getTypeStandard()
        );
    }

    @IsTest
    static void testHandleAfterUpdateCreatesTasks() {

        Group queue = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = 'Change_Managers_Group'
            LIMIT 1
        ];
User u1 = [
    SELECT Id, Email
    FROM User
    WHERE Id = :UserInfo.getUserId()
];


        ChangeRequest cr = new ChangeRequest(
            Subject = 'Test CR',
            Status = 'New',
            AssignedGroupId = queue.Id,
                RequestedById = u1.Id

        );

        insert cr;

        ChangeRequest oldCr = cr.clone(false, true, false, false);

        cr.Status = 'Implementing';

        Map<Id, ChangeRequest> oldMap =
            new Map<Id, ChangeRequest>{
                cr.Id => oldCr
            };

        Test.startTest();

        ChangeRequestTriggerHandler.handleAfterUpdate(
            new List<ChangeRequest>{ cr },
            oldMap
        );

        Test.stopTest();

        List<Task> tasks = [
            SELECT Subject, WhatId
            FROM Task
            WHERE WhatId = :cr.Id
        ];

        System.assertEquals(
            2,
            tasks.size(),
            'Two tasks should be created'
        );

        Set<String> subjects = new Set<String>();

        for (Task t : tasks) {
            subjects.add(t.Subject);
        }

        System.assert(
            subjects.contains(
                ChangeRequestTriggerHandler.SUBJECT_IMPLEMENT
            )
        );

        System.assert(
            subjects.contains(
                ChangeRequestTriggerHandler.SUBJECT_POST_IMPL_TESTING
            )
        );
    }

    @IsTest
    static void testHandleAfterUpdateNoDuplicateTasks() {

        Group queue = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = 'Change_Managers_Group'
            LIMIT 1
        ];
User u = [
    SELECT Id, Email
    FROM User
    WHERE Id = :UserInfo.getUserId()
];


        ChangeRequest cr = new ChangeRequest(
            Subject = 'Duplicate Test',
            Status = 'New',
            AssignedGroupId = queue.Id,
                RequestedById = u.Id
        );
        insert cr;

        insert new Task(
            Subject =
                ChangeRequestTriggerHandler.SUBJECT_IMPLEMENT,
            WhatId = cr.Id,
            OwnerId = UserInfo.getUserId(),
            Status = 'Open',
            Task_Type__c = 'Change Task'
        );

        ChangeRequest oldCr = cr.clone(false, true, false, false);

        cr.Status = 'Implementing';

        Test.startTest();

        ChangeRequestTriggerHandler.handleAfterUpdate(
            new List<ChangeRequest>{ cr },
            new Map<Id, ChangeRequest>{
                cr.Id => oldCr
            }
        );

        Test.stopTest();

               Integer taskCount = [
            SELECT Count()
            FROM Task
            WHERE WhatId = :cr.Id
        ];

        System.assertEquals(
            1,
            taskCount,
            'No duplicate tasks should be created'
        );
    }

    @IsTest
    static void testCloseChangeRequestWithEmptySet() {

        Test.startTest();

        ChangeRequestTriggerHandler.closeChangeRequest(
            new Set<Id>()
        );

        Test.stopTest();

        System.assert(true);
    }
}