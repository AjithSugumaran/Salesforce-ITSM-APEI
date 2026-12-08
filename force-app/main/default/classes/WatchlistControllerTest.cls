/**
 * Basic test for WatchlistController using Watchlist__c (Incident__c + Watchlist_User__c).
 */
@IsTest
private class WatchlistControllerTest {

    private static Id createIncident() {
        if (!Schema.getGlobalDescribe().containsKey('Incident')) {
            return null;
        }
        SObject incident = Schema.getGlobalDescribe().get('Incident').newSObject();
        incident.put('Subject', 'Watchlist Test Incident');
        try {
            insert incident;
            return (Id) incident.get('Id');
        } catch (Exception e) {
            return null;
        }
    }

    @IsTest
    static void testGetWatchlistNullRecordId() {
        List<WatchlistController.WatchlistEntry> entries = WatchlistController.getWatchlist(null);
        System.assertEquals(0, entries.size(), 'Null recordId should return empty list');
    }

    @IsTest
    static void testGetWatchlistWithRecordId() {
        Id incidentId = createIncident();
        if (incidentId == null) {
            return;
        }

        insert new Watchlist__c(
            Incident__c = incidentId,
            Watchlist_User__c = UserInfo.getUserId(),
            Active__c = true
        );

        Test.startTest();
        List<WatchlistController.WatchlistEntry> entries = WatchlistController.getWatchlist(incidentId);
        Test.stopTest();

        System.assertNotEquals(null, entries, 'getWatchlist should return a list');
        System.assertEquals(1, entries.size(), 'One watchlist entry expected');
        System.assertEquals(UserInfo.getUserEmail(), entries[0].email);
    }

    @IsTest
    static void testSearchUsersBlank() {
        List<WatchlistController.WatchlistEntry> entries = WatchlistController.searchUsers('');
        System.assertNotEquals(null, entries, 'searchUsers should return a list');
        System.assertEquals(0, entries.size(), 'Blank term should return empty list');
    }

    @IsTest
    static void testSearchUsersReturnsList() {
        List<WatchlistController.WatchlistEntry> entries = WatchlistController.searchUsers('test');
        System.assertNotEquals(null, entries, 'searchUsers should return a list');
    }

    @IsTest
    static void testCreateSubscriptionNullRecordId() {
        Boolean threw = false;
        try {
            WatchlistController.createSubscription(null, UserInfo.getUserId());
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assertEquals(true, threw, 'Null recordId should throw');
    }

    @IsTest
    static void testCreateAndDeleteSubscription() {
        Id incidentId = createIncident();
        if (incidentId == null) {
            return;
        }

        Test.startTest();
        String entryId = WatchlistController.createSubscription(incidentId, UserInfo.getUserId());
        System.assertNotEquals(null, entryId, 'Create should return watchlist Id');

        Boolean duplicateThrew = false;
        try {
            WatchlistController.createSubscription(incidentId, UserInfo.getUserId());
        } catch (AuraHandledException e) {
            duplicateThrew = true;
        }
        System.assertEquals(true, duplicateThrew, 'Duplicate user should throw');

        WatchlistController.deleteSubscription(incidentId, entryId);
        Test.stopTest();

        Id currentUserId = UserInfo.getUserId();
        Integer remaining = [
            SELECT COUNT()
            FROM Watchlist__c
            WHERE Incident__c = :incidentId AND Watchlist_User__c = :currentUserId
        ];
        System.assertEquals(0, remaining, 'Entry should be deleted');
    }
}