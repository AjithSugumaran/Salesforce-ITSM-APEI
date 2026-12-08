@IsTest
private class GenerateJustificationPdfInvocableTest {

    @IsTest
    static void testGeneratePdf() {

        // Create a test record
        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;

        // Prepare request
        GenerateJustificationPdfInvocable.RequestWrapper req =
            new GenerateJustificationPdfInvocable.RequestWrapper();

        req.recordId = acc.Id;
        req.issueDescription = 'Application outage';
        req.issueStartDate = '2025-01-01';
        req.changeNeeded = 'Deploy emergency fix';
        req.deploymentDateTime = '2025-01-01 18:00';
        req.outageNeeded = 'No';
        req.affectedUsers = 'All users notified';
        req.urgencyReason = 'Production issue';
        req.riskOfWaiting = 'Business disruption';
        req.testingApproval = 'Approved by QA';
        req.postDeployValidation = 'Smoke test';

        List<GenerateJustificationPdfInvocable.RequestWrapper> requests =
            new List<GenerateJustificationPdfInvocable.RequestWrapper>{ req };

        Test.startTest();

        List<GenerateJustificationPdfInvocable.ResponseWrapper> results =
            GenerateJustificationPdfInvocable.generatePdf(requests);

        Test.stopTest();

        // Validate response size
        System.assertEquals(
            1,
            results.size(),
            'One response should be returned'
        );

        GenerateJustificationPdfInvocable.ResponseWrapper response =
            results[0];

        System.assertNotEquals(
            null,
            response.contentVersionId,
            'ContentVersionId should be populated'
        );

        System.assertNotEquals(
            null,
            response.contentDocumentId,
            'ContentDocumentId should be populated'
        );

        // Verify ContentVersion record
        ContentVersion cv = [
            SELECT Id,
                   Title,
                   ContentDocumentId,
                   FirstPublishLocationId
            FROM ContentVersion
            WHERE Id = :response.contentVersionId
            LIMIT 1
        ];

        System.assertEquals(
            'Emergency Change Justification - ' + acc.Id,
            cv.Title
        );

        System.assertEquals(
            response.contentDocumentId,
            cv.ContentDocumentId
        );

        // Verify document link was created
        ContentDocumentLink cdl = [
            SELECT Id,
                   LinkedEntityId,
                   ContentDocumentId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :acc.Id
            AND ContentDocumentId = :response.contentDocumentId
            LIMIT 1
        ];

        System.assertEquals(
            acc.Id,
            cdl.LinkedEntityId
        );
    }

    @IsTest
    static void testGeneratePdf_MultipleRequests() {

        Account acc1 = new Account(Name = 'Account 1');
        Account acc2 = new Account(Name = 'Account 2');

        insert new List<Account>{ acc1, acc2 };

        List<GenerateJustificationPdfInvocable.RequestWrapper> requests =
            new List<GenerateJustificationPdfInvocable.RequestWrapper>();

        GenerateJustificationPdfInvocable.RequestWrapper req1 =
            new GenerateJustificationPdfInvocable.RequestWrapper();
        req1.recordId = acc1.Id;
        req1.issueDescription = 'Issue 1';

        GenerateJustificationPdfInvocable.RequestWrapper req2 =
            new GenerateJustificationPdfInvocable.RequestWrapper();
        req2.recordId = acc2.Id;
        req2.issueDescription = 'Issue 2';

        requests.add(req1);
        requests.add(req2);

        Test.startTest();

        List<GenerateJustificationPdfInvocable.ResponseWrapper> results =
            GenerateJustificationPdfInvocable.generatePdf(requests);

        Test.stopTest();

        System.assertEquals(
            2,
            results.size(),
            'Two PDF records should be generated'
        );

        for (GenerateJustificationPdfInvocable.ResponseWrapper result : results) {
            System.assertNotEquals(null, result.contentVersionId);
            System.assertNotEquals(null, result.contentDocumentId);
        }
    }
}