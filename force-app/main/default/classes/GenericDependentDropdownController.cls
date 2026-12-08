public without sharing class GenericDependentDropdownController {
 
    public without sharing class OptionWrapper {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
 
        public OptionWrapper(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }
 
    /**
     * Fetch parent picklist/dropdown options
     */
    @AuraEnabled(cacheable=true)
    public static List<OptionWrapper> getParentOptions(
        String objectApiName,
        String labelFieldApiName,
        String valueFieldApiName,
        String filterCriteria,
        String orderByField
    ) {
        List<OptionWrapper> options = new List<OptionWrapper>();
        try {
            String query = 'SELECT ' + String.escapeSingleQuotes(labelFieldApiName) + ', ' 
                         + String.escapeSingleQuotes(valueFieldApiName) 
                         + ' FROM ' + String.escapeSingleQuotes(objectApiName);
 
            // Handle filter criteria
            List<String> whereClauses = new List<String>();
 
            // Enforce Queue-only if querying the Group object
            if (objectApiName.equalsIgnoreCase('Group')) {
                whereClauses.add('Type = \'Queue\'');
            }
 
            // Append any additional criteria passed
            if (String.isNotBlank(filterCriteria)) {
                // Avoid duplicating Type = 'Queue' if already in filterCriteria
                if (!objectApiName.equalsIgnoreCase('Group') || !filterCriteria.containsIgnoreCase('Type')) {
                    whereClauses.add('(' + filterCriteria + ')');
                }
            }
 
            if (!whereClauses.isEmpty()) {
                query += ' WHERE ' + String.join(whereClauses, ' AND ');
            }
 
            // Sorting
            if (String.isNotBlank(orderByField)) {
                query += ' ORDER BY ' + String.escapeSingleQuotes(orderByField) + ' ASC';
            } else {
                query += ' ORDER BY ' + String.escapeSingleQuotes(labelFieldApiName) + ' ASC';
            }
 
            query += ' LIMIT 1000';
 
            List<SObject> records = Database.query(query);
            SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, records);
 
            for (SObject rec : decision.getRecords()) {
                String label = String.valueOf(rec.get(labelFieldApiName));
                String val = String.valueOf(rec.get(valueFieldApiName));
                options.add(new OptionWrapper(label, val));
            }
        } catch (Exception ex) {
            throw new AuraHandledException('Error fetching parent options: ' + ex.getMessage());
        }
        return options;
    }
 
    /**
     * Fetch child options based on selected parent record.
     */
    @AuraEnabled
    public static List<OptionWrapper> getChildOptions(
        String selectedParentId,
        String childObjectApiName,
        String childLabelFieldApiName,
        String childValueFieldApiName,
        String childParentFilterField,
        String additionalFilter,
        Boolean isJunction,
        String targetObjectApiName,
        String targetIdFieldApiName,
        String targetLabelFieldApiName
    ) {
        List<OptionWrapper> options = new List<OptionWrapper>();
        if (String.isBlank(selectedParentId)) {
            return options;
        }
 
        try {
            if (isJunction != null && isJunction) {
                // Junction mode (e.g., Group -> GroupMember -> User)
                String junctionQuery = 'SELECT ' + String.escapeSingleQuotes(childValueFieldApiName) 
                                     + ' FROM ' + String.escapeSingleQuotes(childObjectApiName)
                                     + ' WHERE ' + String.escapeSingleQuotes(childParentFilterField) + ' = :selectedParentId';
 
                if (String.isNotBlank(additionalFilter)) {
                    junctionQuery += ' AND (' + additionalFilter + ')';
                }
 
                List<SObject> junctionRecords = Database.query(junctionQuery);
                Set<Id> targetIds = new Set<Id>();
                for (SObject rec : junctionRecords) {
                    Id tid = (Id) rec.get(childValueFieldApiName);
                    // Ensure we only collect User IDs (User ID prefix is 005)
                    if (tid != null && String.valueOf(tid).startsWith('005')) {
                        targetIds.add(tid);
                    }
                }
 
                if (!targetIds.isEmpty()) {
                    String targetQuery = 'SELECT ' + String.escapeSingleQuotes(targetLabelFieldApiName) + ', '
                                       + String.escapeSingleQuotes(targetIdFieldApiName)
                                       + ' FROM ' + String.escapeSingleQuotes(targetObjectApiName)
                                       + ' WHERE ' + String.escapeSingleQuotes(targetIdFieldApiName) + ' IN :targetIds'
                                       + ' AND IsActive = true' // Ensures only active users show
                                       + ' ORDER BY ' + String.escapeSingleQuotes(targetLabelFieldApiName) + ' ASC LIMIT 1000';
 
                    List<SObject> targets = Database.query(targetQuery);
                    SObjectAccessDecision targetDecision = Security.stripInaccessible(AccessType.READABLE, targets);
                    for (SObject rec : targetDecision.getRecords()) {
                        options.add(new OptionWrapper(
                            String.valueOf(rec.get(targetLabelFieldApiName)),
                            String.valueOf(rec.get(targetIdFieldApiName))
                        ));
                    }
                }
            } else {
                // Direct relationship mode (e.g., Account -> Contact)
                String directQuery = 'SELECT ' + String.escapeSingleQuotes(childLabelFieldApiName) + ', ' 
                                   + String.escapeSingleQuotes(childValueFieldApiName) 
                                   + ' FROM ' + String.escapeSingleQuotes(childObjectApiName)
                                   + ' WHERE ' + String.escapeSingleQuotes(childParentFilterField) + ' = :selectedParentId';
 
                if (String.isNotBlank(additionalFilter)) {
                    directQuery += ' AND (' + additionalFilter + ')';
                }
 
                directQuery += ' ORDER BY ' + String.escapeSingleQuotes(childLabelFieldApiName) + ' ASC LIMIT 1000';
 
                List<SObject> childRecords = Database.query(directQuery);
                SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, childRecords);
                for (SObject rec : decision.getRecords()) {
                    options.add(new OptionWrapper(
                        String.valueOf(rec.get(childLabelFieldApiName)),
                        String.valueOf(rec.get(childValueFieldApiName))
                    ));
                }
            }
        } catch (Exception ex) {
            throw new AuraHandledException('Error fetching child options: ' + ex.getMessage());
        }
        return options;
    }
    /**
    * Processes the assignment for the current record.
    */
   @AuraEnabled
public static void updateRecordAssignment(String recordId, String selectedGroupId, String selectedUserId) {
    try {
        if (String.isBlank(recordId)) {
            throw new AuraHandledException('Invalid or missing Record ID.');
        }
 
        Id targetId = (Id) recordId.trim();
        Schema.SObjectType sObjectType = targetId.getSObjectType();
        String objectName = sObjectType.getDescribe().getName();
 
        if (objectName == 'ServiceRequest' || 
            objectName == 'ChangeRequest'  || 
            objectName == 'Incident'       || 
            objectName == 'Problem') {
 
            SObject recordToUpdate = sObjectType.newSObject(targetId);
            
            // Always set Assigned Group
            recordToUpdate.put('AssignedGroupId', selectedGroupId);
 
            // If a user was chosen, set it. Otherwise, clear it out (null)
            if (String.isNotBlank(selectedUserId)) {
                recordToUpdate.put('AssignedUserId', (Id) selectedUserId.trim());
            } else {
                recordToUpdate.put('AssignedUserId', null);
            }
 			System.debug('recordToUpdate-->'+recordToUpdate);
            update recordToUpdate;
 
        } else {
            throw new AuraHandledException('Unsupported object type: ' + objectName);
        }
 
    } catch (Exception ex) {
        throw new AuraHandledException(ex.getMessage());
    }
}
 
}