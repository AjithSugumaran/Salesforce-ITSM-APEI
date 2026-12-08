public with sharing class EIReportingIssueController {

    @AuraEnabled
    public static Id createRequest(
        String requestJson,
        Id businessContactId
    ) {

        if (String.isBlank(requestJson)) {
            throw new AuraHandledException(
                'Request information is required.'
            );
        }

        Map<String, Object> data;

        try {
            data = (Map<String, Object>)
                JSON.deserializeUntyped(requestJson);
        } catch (Exception e) {
            throw new AuraHandledException(
                'Invalid request information.'
            );
        }

        validateRequest(data);

        Case newCase = new Case();

        newCase.Subject =
            'EI - Reporting Issue - ' +
            String.valueOf(data.get('reportName'));

        newCase.Origin = 'Web';
        newCase.Status = 'New';

        if (businessContactId != null) {
            newCase.ContactId = businessContactId;
        }

        newCase.Description = JSON.serializePretty(data);

        insert newCase;

        return newCase.Id;
    }

    private static void validateRequest(
        Map<String, Object> data
    ) {

        validateRequired(data, 'reportName');
        validateRequired(data, 'issueType');
        validateRequired(data, 'whatHappened');
        validateRequired(data, 'expectedResult');
        validateRequired(data, 'affectedAudience');

        String issueType =
            String.valueOf(data.get('issueType'));

        if (
            issueType == 'Numbers or information appear incorrect' ||
            issueType == 'Information is incorrect'
        ) {
            validateRequired(data, 'incorrectInformation');
            validateRequired(data, 'reportShowing');
        }

        if (issueType == 'Information is missing') {
            validateRequired(data, 'missingLocation');
            validateRequired(data, 'missingInformation');
            validateRequired(data, 'previouslyAvailable');
        }

        if (issueType == 'A report or feature isn’t working') {

            validateRequired(data, 'featureError');
            validateRequired(data, 'attemptedAction');
            validateRequired(data, 'frequency');

            if (
                data.get('featureError') ==
                'An error message appears'
            ) {
                validateRequired(data, 'errorMessage');
            }
        }

        if (
            issueType ==
            'Information is outdated or not refreshing'
        ) {
            validateRequired(data, 'outdatedInformation');
            validateRequired(data, 'latestDate');
            validateRequired(data, 'expectedUpdate');
        }

        if (data.get('businessDeadline') == 'Yes') {
            validateRequired(data, 'deadlineType');
            validateRequired(data, 'deadlineDate');
        }
    }

    private static void validateRequired(
        Map<String, Object> data,
        String fieldName
    ) {

        Object value = data.get(fieldName);

        if (
            value == null ||
            String.isBlank(String.valueOf(value))
        ) {
            throw new AuraHandledException(
                'Please provide ' + fieldName + '.'
            );
        }
    }
}