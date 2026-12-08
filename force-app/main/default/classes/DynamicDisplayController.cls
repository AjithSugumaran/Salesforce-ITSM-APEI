public without sharing class DynamicDisplayController {
    
    @AuraEnabled(cacheable=false)
    public static String getRecordField(String objectName, String fieldToReturn, String fieldToCompare, String compareValue) {
        System.debug('compareValue-' + compareValue);
        
        String query = 'SELECT ' + String.escapeSingleQuotes(fieldToReturn) + 
                       ' FROM ' + String.escapeSingleQuotes(objectName) + 
                       ' WHERE ' + String.escapeSingleQuotes(fieldToCompare) + 
                       ' = :compareValue LIMIT 1';
        
        try {
            System.debug('query-' + query);
            List<SObject> records = Database.query(query, AccessLevel.SYSTEM_MODE);
            System.debug('records-' + records);

            if (!records.isEmpty()) {
                System.debug('rtn-' + extractFieldValue(records[0], fieldToReturn));
                return extractFieldValue(records[0], fieldToReturn);
            } else {
                return ''; 
            }
        } catch (Exception e) {
            throw new AuraHandledException('Record not found or invalid query: ' + e.getMessage());
        }

        
    }

    private static String extractFieldValue(SObject record, String fieldToReturn) {
        if (!fieldToReturn.contains('.')) {
            return String.valueOf(record.get(fieldToReturn));
        }
        
        List<String> fieldParts = fieldToReturn.split('\\.');
        SObject currentRecord = record;
        
        for (Integer i = 0; i < fieldParts.size() - 1; i++) {
            currentRecord = currentRecord.getSObject(fieldParts[i]);
            if (currentRecord == null) {
                return null; 
            }
        }
        
        return String.valueOf(currentRecord.get(fieldParts[fieldParts.size() - 1]));
    }
}