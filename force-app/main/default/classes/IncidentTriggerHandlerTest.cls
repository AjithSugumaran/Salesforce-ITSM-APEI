@IsTest(SeeAllData=true)
private class IncidentTriggerHandlerTest {
 
    @IsTest
    static void testAssignedGroupUpdatesOwner(){
         Group queueRecord = [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue' AND DeveloperName = 'CRM'
            LIMIT 1
        ];
 
        Incident inc = [
            SELECT Id, OwnerId, AssignedGroupId
            FROM Incident WHERE Status = 'New'
            LIMIT 1
        ];
 
        Test.startTest();
 
        inc.AssignedGroupId = queueRecord.Id;
        inc.AssignedUserId = null;
        update inc;
 
        Test.stopTest();
 
        Incident result = [
            SELECT OwnerId, AssignedGroupId
            FROM Incident
            WHERE Id = :inc.Id
        ];
 
       
    }
}