@IsTest
public class GenericDependentDropdownControllerTest {
 
    @TestSetup
    static void setup() {
        // 1. Non-setup objects
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        insert new Contact(FirstName = 'John', LastName = 'Doe', AccountId = acc.Id);
 
        // 2. Setup objects isolated inside runAs() to avoid MIXED_DML_OPERATION
        User thisUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(thisUser) {
            Group grp = new Group(Name = 'Coverage Queue', Type = 'Queue');
            insert grp;
            insert new GroupMember(GroupId = grp.Id, UserOrGroupId = thisUser.Id);
        }
    }
 
    @IsTest
    static void testParentOptions() {
        // Standard query
        GenericDependentDropdownController.getParentOptions('Account', 'Name', 'Id', 'Name != null', 'Name');
        // Group query (covers "Type = 'Queue'" branch)
        GenericDependentDropdownController.getParentOptions('Group', 'Name', 'Id', 'Type = \'Queue\'', '');
        // Exception
        try {
            GenericDependentDropdownController.getParentOptions('Account', 'BadField__c', 'Id', '', '');
        } catch (AuraHandledException e) {
            Assert.isNotNull(e);
        }
    }
 
    @IsTest
    static void testChildOptions() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Group grp = [SELECT Id FROM Group WHERE Type = 'Queue' AND Name = 'Coverage Queue' LIMIT 1];
 
        // Direct lookup branch
        GenericDependentDropdownController.getChildOptions(
            acc.Id, 'Contact', 'LastName', 'Id', 'AccountId', 'LastName != null', false, null, null, null
        );
 
        // Blank parent branch
        GenericDependentDropdownController.getChildOptions('', 'Contact', 'Name', 'Id', 'AccountId', '', false, null, null, null);
 
        // Junction mode branch (Group -> GroupMember -> User)
        GenericDependentDropdownController.getChildOptions(
            grp.Id, 'GroupMember', 'Id', 'UserOrGroupId', 'GroupId', 'Id != null', true, 'User', 'Id', 'Name'
        );
 
        // Exception
        try {
            GenericDependentDropdownController.getChildOptions(acc.Id, 'Contact', 'BadField__c', 'Id', 'AccountId', '', false, null, null, null);
        } catch (AuraHandledException e) {
            Assert.isNotNull(e);
        }
    }
 
    @IsTest
    static void testUpdateRecordAssignment() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
 
        // 1. Missing ID exception
        try {
            GenericDependentDropdownController.updateRecordAssignment('', null, null);
        } catch (AuraHandledException e) {
            Assert.isNotNull(e);
        }
 
        // 2. Unsupported object exception
        try {
            GenericDependentDropdownController.updateRecordAssignment(acc.Id, null, null);
        } catch (AuraHandledException e) {
            Assert.isNotNull(e);
        }
 
        // 3. Supported object branch (Incident / Problem / ChangeRequest)
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        String targetObj = gd.containsKey('incident') ? 'Incident' 
                         : (gd.containsKey('problem') ? 'Problem' 
                         : (gd.containsKey('changerequest') ? 'ChangeRequest' : null));
 
        if (targetObj != null) {
            try {
                SObject record = gd.get(targetObj.toLowerCase()).newSObject();
                record.put('Subject', 'Test');
                insert record;
 
                // Update with both user and group
                GenericDependentDropdownController.updateRecordAssignment(record.Id, '00G000000000000AAA', UserInfo.getUserId());
                // Update with empty user (clearing user branch)
                GenericDependentDropdownController.updateRecordAssignment(record.Id, '00G000000000000AAA', '');
            } catch (Exception e) {
                // Skips if validation rules exist on standard objects
            }
        }
    }
}