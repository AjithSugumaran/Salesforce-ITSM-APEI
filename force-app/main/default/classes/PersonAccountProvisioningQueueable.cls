public class PersonAccountProvisioningQueueable implements Queueable {

    private final List<Id> userIds;

    public PersonAccountProvisioningQueueable(List<Id> userIds) {
        this.userIds = userIds;
    }

    public void execute(QueueableContext qc) {
        if (userIds == null || userIds.isEmpty()) {
            return;
        }

        List<User> users = [
            SELECT Id, FirstName, LastName, Email, Phone ,EmployeeNumber
            FROM User     WHERE Id IN :userIds
        ];

        if (users.isEmpty()) {   return;
        }

        RecordType personRt;
        try {  personRt = [
                SELECT Id
                FROM RecordType
                WHERE SObjectType = 'Account' AND IsPersonType = true
                LIMIT 1
            ];
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Person Account RecordType not found or query failed: ' + e.getMessage());
            return;
        }

        List<Account> accountsToInsert = new List<Account>();  List<Id> orderedUserIds = new List<Id>();

        for (User usr : users) {  String lastName = String.isBlank(usr.LastName) ? 'Community User' : usr.LastName;

            accountsToInsert.add(new Account(
                RecordTypeId    = personRt.Id,
                FirstName       = usr.FirstName,
                LastName        = lastName,
                PersonEmail     = usr.Email,
                PersonHomePhone = usr.Phone
            ));
            orderedUserIds.add(usr.Id);
        }

        Database.SaveResult[] results = Database.insert(accountsToInsert, false);

        List<Id> insertedAccountIds = new List<Id>();
        Map<Id, Id> accountIdToUserId = new Map<Id, Id>();

        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                insertedAccountIds.add(accountsToInsert[i].Id);
                accountIdToUserId.put(accountsToInsert[i].Id, orderedUserIds[i]);
            } else {
                System.debug(
                    LoggingLevel.ERROR,
                    'Failed to create Person Account for user ' + orderedUserIds[i] + ': ' + results[i].getErrors()
                );
            }
        }

        if (insertedAccountIds.isEmpty()) {
            return;
        }

       
Map<Id, Id> userIdToContactId = new Map<Id, Id>();
List<Employee2> employeesToInsert = new List<Employee2>();

Integer nextNumber = 1;

List<Employee2> latestEmp = [
    SELECT EmployeeNumber
    FROM Employee2
    WHERE EmployeeNumber != null
    ORDER BY CreatedDate DESC
    LIMIT 1
];

if (!latestEmp.isEmpty()) {
    String empNum = latestEmp[0].EmployeeNumber;

    if (empNum != null && empNum.startsWith('EMP')) {
        try {
            nextNumber = Integer.valueOf(empNum.replace('EMP', '')) + 1;
        } catch (Exception e) {
            nextNumber = 1;
        }
    }
}
Map<Id, User> userMap = new Map<Id, User>(users);

for (Account acc : [
    SELECT Id, Name, PersonEmail, PersonContactId
    FROM Account
    WHERE Id IN :insertedAccountIds
]) {
    Id relatedUserId = accountIdToUserId.get(acc.Id);

    if (relatedUserId == null || acc.PersonContactId == null) {
        continue;
    }

    User usr = userMap.get(relatedUserId);

    userIdToContactId.put(relatedUserId, acc.PersonContactId);

    employeesToInsert.add(
        new Employee2(
            EmployeeNumber  = usr.EmployeeNumber,
            AlternateEmail  = acc.PersonEmail,
            EmployeeStatus  = 'Active',
            User__c         = relatedUserId,
            ContactId       = acc.PersonContactId,
            StatusStartDate = Date.today()
        )
    );
}
/*for (Account acc : [
    SELECT Id, Name, PersonEmail, PersonContactId
    FROM Account
    WHERE Id IN :insertedAccountIds
]) {

    Id relatedUserId = accountIdToUserId.get(acc.Id);

    if (relatedUserId == null || acc.PersonContactId == null) {
        continue;
    }

    userIdToContactId.put(relatedUserId, acc.PersonContactId);

    employeesToInsert.add(
        new Employee2(
            EmployeeNumber  = 'EMP' + String.valueOf(nextNumber),
            AlternateEmail  = acc.PersonEmail,
            EmployeeStatus  = 'Active',
            User__c         = relatedUserId,
            ContactId       = acc.PersonContactId,
            StatusStartDate = Date.today()
        )
    );

    nextNumber++;
}*/
if (!employeesToInsert.isEmpty()) {
            Database.SaveResult[] employeeResults = Database.insert(employeesToInsert, false);
            for (Integer i = 0; i < employeeResults.size(); i++) {
                if (!employeeResults[i].isSuccess()) {
                    System.debug(
                        LoggingLevel.ERROR,
                        'Failed to create Employee2 record: ' + employeeResults[i].getErrors()
                    );
                }
            }
        }

        if (!userIdToContactId.isEmpty() && !Test.isRunningTest()) {
            System.enqueueJob(new UserContactLinkQueueable(userIdToContactId));
        } else if (!userIdToContactId.isEmpty()) {
           
            new UserContactLinkQueueable(userIdToContactId).linkContactsSync();
        }
    }
}