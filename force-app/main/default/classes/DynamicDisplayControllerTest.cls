@IsTest
public class DynamicDisplayControllerTest {
 
    @TestSetup
    static void setupData() {
        Account testAccount = new Account(
            Name = 'Acme Corp',
            AccountNumber = 'ACC-9999'
        );
        insert testAccount;
 
        Contact testContact = new Contact(
            FirstName = 'Jane',
            LastName = 'Doe',
            AccountId = testAccount.Id,
            Email = 'jane.doe@example.com'
        );
        insert testContact;
    }
 
    @IsTest
    static void testGetRecordField_StandardField() {
        Test.startTest();
        String result = DynamicDisplayController.getRecordField(
            'Account',
            'Name',
            'AccountNumber',
            'ACC-9999'
        );
        Test.stopTest();
 
        Assert.areEqual('Acme Corp', result, 'Should return the Account Name.');
    }
 
    @IsTest
    static void testGetRecordField_RelationshipField() {
        Test.startTest();
        String result = DynamicDisplayController.getRecordField(
            'Contact',
            'Account.Name',
            'Email',
            'jane.doe@example.com'
        );
        Test.stopTest();
 
        Assert.areEqual('Acme Corp', result, 'Should traverse relationship and return parent Account Name.');
    }
 
    @IsTest
    static void testGetRecordField_RelationshipFieldNullParent() {
        // Contact without an Account to hit the (currentRecord == null) branch
        Contact orphanContact = new Contact(
            LastName = 'Orphan',
            Email = 'orphan@example.com'
        );
        insert orphanContact;
 
        Test.startTest();
        String result = DynamicDisplayController.getRecordField(
            'Contact',
            'Account.Name',
            'Email',
            'orphan@example.com'
        );
        Test.stopTest();
 
        Assert.isNull(result, 'Should return null when the traversed parent record is absent.');
    }
 
    @IsTest
    static void testGetRecordField_NoRecordFound() {
        Test.startTest();
        String result = DynamicDisplayController.getRecordField(
            'Account',
            'Name',
            'AccountNumber',
            'NON_EXISTENT_ACC'
        );
        Test.stopTest();
 
        Assert.areEqual('', result, 'Should return an empty string when no record matches.');
    }
 
    @IsTest
    static void testGetRecordField_InvalidQueryException() {
        Boolean exceptionCaught = false;
 
        Test.startTest();
        try {
            // Pass an invalid field name to trigger Database.query exception
            DynamicDisplayController.getRecordField(
                'Account',
                'InvalidField__c',
                'AccountNumber',
                'ACC-9999'
            );
        } catch (AuraHandledException e) {
            exceptionCaught = true;
        }
        Test.stopTest();
 
        Assert.isTrue(exceptionCaught, 'An AuraHandledException should be thrown for invalid field queries.');
    }
}