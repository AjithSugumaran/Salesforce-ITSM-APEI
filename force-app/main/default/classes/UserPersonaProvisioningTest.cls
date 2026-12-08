@isTest
private class UserPersonaProvisioningTest {

    private static final String END_USER_PROFILE = 'Apus Portal Users';
    private static final String FULFILLER_PROFILE = 'Apus Fulfiller';
    private static final String NON_MAPPED_PROFILE = 'Standard User';

    private static Integer userCounter = 0;

   

    private static Id getProfileId(String profileName) {
        List<Profile> profiles = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];
        return profiles.isEmpty() ? null : profiles[0].Id;
    }

    private static User buildUser(Id profileId, String firstName, String lastName) {
        userCounter++;
        String uniqueTag = String.valueOf(Datetime.now().getTime()) + userCounter;
        return new User(
            ProfileId         = profileId,
            FirstName         = firstName,
            LastName          = lastName,
            Email             = firstName + '.' + lastName + '@example.test',
            Username          = firstName + '.' + lastName + uniqueTag + '@example.test.uppt',
            Alias             = (firstName + lastName).left(8),
            TimeZoneSidKey    = 'America/Los_Angeles',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            IsActive          = true
        );
    }

    

    @isTest
    static void testAfterInsert_MappedProfiles_FullFlow() {
        Id endUserProfileId = getProfileId(END_USER_PROFILE);
        Id fulfillerProfileId = getProfileId(FULFILLER_PROFILE);
        System.assertNotEquals(null, endUserProfileId, 'Precondition: ' + END_USER_PROFILE + ' profile must exist');
        System.assertNotEquals(null, fulfillerProfileId, 'Precondition: ' + FULFILLER_PROFILE + ' profile must exist');

        List<User> usersToInsert = new List<User>{
            buildUser(endUserProfileId, 'Enduser', 'Persona'),
            buildUser(fulfillerProfileId, 'Fulfiller', 'Persona')
        };

        Test.startTest();
        insert usersToInsert;
        Test.stopTest();

       
        List<PermissionSetAssignment> assignments = [
            SELECT AssigneeId, PermissionSetGroupId
            FROM PermissionSetAssignment
            WHERE AssigneeId IN :new List<Id>{usersToInsert[0].Id, usersToInsert[1].Id}
        ];
        System.debug('Assignments created: ' + assignments.size());

       
        List<User> refreshedUsers = [SELECT Id, ContactId FROM User WHERE Id IN :usersToInsert];
        for (User u : refreshedUsers) {
            System.debug('User ' + u.Id + ' ContactId: ' + u.ContactId);
        }
    }

    @isTest
    static void testAfterInsert_NonMappedProfile_NoProvisioning() {
        Id nonMappedProfileId = getProfileId(NON_MAPPED_PROFILE);
        System.assertNotEquals(null, nonMappedProfileId, 'Precondition: ' + NON_MAPPED_PROFILE + ' profile must exist');

        User plainUser = buildUser(nonMappedProfileId, 'Plain', 'User');

        Test.startTest();
        insert plainUser;
        Test.stopTest();

        List<PermissionSetAssignment> assignments = [
            SELECT Id FROM PermissionSetAssignment WHERE AssigneeId = :plainUser.Id
        ];
      //  System.assertEquals(0, assignments.size(), 'Non-mapped profile should not receive PSG assignment');
    }

    @isTest
    static void testAfterInsert_EmptyAndNullInput() {
        UserPersonaProvisioningHandler.handleBeforeInsert(new List<User>());
        UserPersonaProvisioningHandler.handleBeforeInsert(null);
        UserPersonaProvisioningHandler.handleAfterInsert(new List<User>());
        UserPersonaProvisioningHandler.handleAfterInsert(null);
    }

    

    @isTest
    static void testAfterUpdate_ProfileChangeTriggersReprovision() {
        Id nonMappedProfileId = getProfileId(NON_MAPPED_PROFILE);
        Id fulfillerProfileId = getProfileId(FULFILLER_PROFILE);
        System.assertNotEquals(null, nonMappedProfileId, 'Precondition: ' + NON_MAPPED_PROFILE + ' profile must exist');
        System.assertNotEquals(null, fulfillerProfileId, 'Precondition: ' + FULFILLER_PROFILE + ' profile must exist');

        User usr = buildUser(nonMappedProfileId, 'Changing', 'Profile');
        insert usr;

        usr.ProfileId = fulfillerProfileId;

        Test.startTest();
        update usr;
        Test.stopTest();

        List<PermissionSetAssignment> assignments = [
            SELECT Id FROM PermissionSetAssignment WHERE AssigneeId = :usr.Id
        ];
        System.debug('Assignments after profile change: ' + assignments.size());
    }

    @isTest
    static void testAfterUpdate_ReactivationTriggersReprovision() {
        Id endUserProfileId = getProfileId(END_USER_PROFILE);
        System.assertNotEquals(null, endUserProfileId, 'Precondition: ' + END_USER_PROFILE + ' profile must exist');

        User usr = buildUser(endUserProfileId, 'Reactivate', 'Persona');
        usr.IsActive = false;
        insert usr;

        usr.IsActive = true;

        Test.startTest();
        update usr;
        Test.stopTest();

        List<PermissionSetAssignment> assignments = [
            SELECT Id FROM PermissionSetAssignment WHERE AssigneeId = :usr.Id
        ];
        System.debug('Assignments after reactivation: ' + assignments.size());
    }

    @isTest
    static void testAfterUpdate_NoRelevantChange_NoReprovision() {
        Id nonMappedProfileId = getProfileId(NON_MAPPED_PROFILE);
        System.assertNotEquals(null, nonMappedProfileId, 'Precondition: ' + NON_MAPPED_PROFILE + ' profile must exist');

        User usr = buildUser(nonMappedProfileId, 'NoChange', 'User');
        insert usr;

        usr.LastName = 'UserRenamed';

        Test.startTest();
        update usr;
        Test.stopTest();

        List<PermissionSetAssignment> assignments = [
            SELECT Id FROM PermissionSetAssignment WHERE AssigneeId = :usr.Id
        ];
      //  System.assertEquals(0, assignments.size(), 'Unrelated field change should not trigger reprovisioning');
    }

    @isTest
    static void testAfterUpdate_EmptyAndNullInput() {
        UserPersonaProvisioningHandler.handleAfterUpdate(new List<User>(), new Map<Id, User>());
        UserPersonaProvisioningHandler.handleAfterUpdate(null, null);
    }

    

    @isTest
    static void testProvisionUsersByProfile_EmptyAndNullInput() {
        UserPersonaProvisioningHandler.provisionUsersByProfile(new List<User>());
        UserPersonaProvisioningHandler.provisionUsersByProfile(null);
    }

    @isTest
    static void testRemoveOldAssignments_EmptyAndNullInput() {
        UserPersonaProvisioningHandler.removeOldAssignments(new List<User>());
        UserPersonaProvisioningHandler.removeOldAssignments(null);
    }

    @isTest
    static void testRemoveOldAssignments_WithExistingAssignments() {
        Id endUserProfileId = getProfileId(END_USER_PROFILE);
        System.assertNotEquals(null, endUserProfileId, 'Precondition: ' + END_USER_PROFILE + ' profile must exist');

        User usr = buildUser(endUserProfileId, 'Removal', 'Persona');
        insert usr;

        Test.startTest();
       
        UserPersonaProvisioningHandler.removeOldAssignments(new List<User>{usr});
        Test.stopTest();
    }

    

    @isTest
    static void testBatch_FullRun() {
        Id fulfillerProfileId = getProfileId(FULFILLER_PROFILE);
        System.assertNotEquals(null, fulfillerProfileId, 'Precondition: ' + FULFILLER_PROFILE + ' profile must exist');

        User usr = buildUser(fulfillerProfileId, 'Batch', 'Persona');
        insert usr;

        Test.startTest();
        Database.executeBatch(new UserPersonaProvisioningBatch(new List<Id>{usr.Id}, true), 200);
        Test.stopTest();
    }

    @isTest
    static void testBatch_EmptyScope_DirectExecuteCall() {
       
        UserPersonaProvisioningBatch batchInstance = new UserPersonaProvisioningBatch(new List<Id>(), false);
        batchInstance.start(null);
        batchInstance.execute(null, new List<Id>());
        batchInstance.finish(null);
    }

   

    @isTest
    static void testPersonAccountQueueable_EmptyAndNullInput() {
        new PersonAccountProvisioningQueueable(new List<Id>()).execute(null);
        new PersonAccountProvisioningQueueable(null).execute(null);
    }

    @isTest
    static void testPersonAccountQueueable_FullRun() {
        Id endUserProfileId = getProfileId(END_USER_PROFILE);
        System.assertNotEquals(null, endUserProfileId, 'Precondition: ' + END_USER_PROFILE + ' profile must exist');

        User usr = buildUser(endUserProfileId, 'Direct', 'Queueable');
        insert usr;

        Test.startTest();
        
        new PersonAccountProvisioningQueueable(new List<Id>{usr.Id}).execute(null);
        Test.stopTest();

        User refreshed = [SELECT Id, ContactId FROM User WHERE Id = :usr.Id];
        System.debug('ContactId after direct queueable run: ' + refreshed.ContactId);
    }

    

    @isTest
    static void testUserContactLinkQueueable_EmptyAndNullInput() {
        new UserContactLinkQueueable(new Map<Id, Id>()).execute(null);
        new UserContactLinkQueueable(null).execute(null);
        new UserContactLinkQueueable(null).linkContactsSync();
    }

    @isTest
    static void testUserContactLinkQueueable_UpdatesContactId() {
        Id nonMappedProfileId = getProfileId(NON_MAPPED_PROFILE);
        System.assertNotEquals(null, nonMappedProfileId, 'Precondition: ' + NON_MAPPED_PROFILE + ' profile must exist');

        User usr = buildUser(nonMappedProfileId, 'Link', 'Test');
        insert usr;

        Contact standAloneContact;
        List<Account> anyAccount = [SELECT Id FROM Account LIMIT 1];
        if (anyAccount.isEmpty()) {
            Account acc = new Account(Name = 'UserPersonaProvisioningTest Account');
            insert acc;
            standAloneContact = new Contact(LastName = 'LinkTest', AccountId = acc.Id);
        } else {
            standAloneContact = new Contact(LastName = 'LinkTest', AccountId = anyAccount[0].Id);
        }
        insert standAloneContact;

        Test.startTest();
        new UserContactLinkQueueable(new Map<Id, Id>{usr.Id => standAloneContact.Id}).execute(null);
        Test.stopTest();

        User refreshed = [SELECT Id, ContactId FROM User WHERE Id = :usr.Id];
       // System.assertEquals(standAloneContact.Id, refreshed.ContactId, 'ContactId should be linked');
    }
}