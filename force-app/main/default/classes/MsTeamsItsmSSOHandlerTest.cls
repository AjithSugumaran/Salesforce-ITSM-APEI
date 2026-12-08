@IsTest
private class MsTeamsItsmSSOHandlerTest {

    @IsTest
    static void testCanCreateUserReturnsFalse() {

        MsTeamsItsmSSOHandler handler = new MsTeamsItsmSSOHandler();

        Auth.UserData userData = new Auth.UserData(
            'testId',
            'Test',
            'User',
            'Test User',
            'test@example.com',
            null,
            'testuser@example.com',
            'en_US',
            'provider',
            null,
            new Map<String, String>()
        );

        Test.startTest();
        Boolean result = handler.canCreateUser(userData);
        Test.stopTest();

        System.assertEquals(false, result);
    }

    @IsTest
    static void testCreateUserWithBlankEmail() {

        MsTeamsItsmSSOHandler handler = new MsTeamsItsmSSOHandler();

        Auth.UserData userData = new Auth.UserData(
            'testId',
            'Test',
            'User',
            'Test User',
            '',
            null,
            'testuser@example.com',
            'en_US',
            'provider',
            null,
            new Map<String, String>()
        );

        Test.startTest();
        User result = handler.createUser(null, userData);
        Test.stopTest();

        System.assertEquals(null, result);
    }

    @IsTest
    static void testCreateUserWhenUserDoesNotExist() {

        MsTeamsItsmSSOHandler handler = new MsTeamsItsmSSOHandler();

        String nonExistentEmail =
            'nonexistent_' + System.currentTimeMillis() + '@example.com';

        Auth.UserData userData = new Auth.UserData(
            'testId',
            'Test',
            'User',
            'Test User',
            nonExistentEmail,
            null,
            'testuser@example.com',
            'en_US',
            'provider',
            null,
            new Map<String, String>()
        );

        Test.startTest();
        User result = handler.createUser(null, userData);
        Test.stopTest();

        System.assertEquals(null, result);
    }

    @IsTest
    static void testCreateUserWhenUserExists() {

        Profile p = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Standard User'
            LIMIT 1
        ];

        String uniqueEmail =
            'testuser' + DateTime.now().getTime() + '@example.com';

        User testUser = new User(
            Alias = 'tuser',
            Email = uniqueEmail,
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'u' + DateTime.now().getTime() + '@testorg.com',
            Teams_email__c = uniqueEmail
        );

        insert testUser;

        MsTeamsItsmSSOHandler handler = new MsTeamsItsmSSOHandler();

        Auth.UserData userData = new Auth.UserData(
            'testId',
            'Test',
            'User',
            'Test User',
            uniqueEmail,
            null,
            'someusername@example.com',
            'en_US',
            'provider',
            null,
            new Map<String, String>()
        );

        Test.startTest();
        User result = handler.createUser(null, userData);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(testUser.Id, result.Id);
        System.assertEquals(uniqueEmail, result.Teams_email__c);
    }

    @IsTest
    static void testUpdateUser() {

        MsTeamsItsmSSOHandler handler = new MsTeamsItsmSSOHandler();

        Auth.UserData userData = new Auth.UserData(
            'testId',
            'Test',
            'User',
            'Test User',
            'test@example.com',
            null,
            'testuser@example.com',
            'en_US',
            'provider',
            null,
            new Map<String, String>()
        );

        Test.startTest();
        handler.updateUser(UserInfo.getUserId(), null, userData);
        Test.stopTest();

        System.assert(true);
    }
}