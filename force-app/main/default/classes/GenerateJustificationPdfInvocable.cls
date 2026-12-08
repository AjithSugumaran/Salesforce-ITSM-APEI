public with sharing class GenerateJustificationPdfInvocable {

    public class RequestWrapper {
        @InvocableVariable(required=true label='Record Id')
        public Id recordId;

        @InvocableVariable(label='Issue Description')
        public String issueDescription;

        @InvocableVariable(label='Issue Start Date')
        public String issueStartDate;

        @InvocableVariable(label='Change Needed')
        public String changeNeeded;

        @InvocableVariable(label='Deployment Date/Time')
        public String deploymentDateTime;

        @InvocableVariable(label='Outage Needed')
        public String outageNeeded;

        @InvocableVariable(label='Affected Users/Notified')
        public String affectedUsers;

        @InvocableVariable(label='Urgency Reason')
        public String urgencyReason;

        @InvocableVariable(label='Risk Of Waiting')
        public String riskOfWaiting;

        @InvocableVariable(label='Testing And Approval')
        public String testingApproval;

        @InvocableVariable(label='Post Deployment Validation')
        public String postDeployValidation;
    }

    public class ResponseWrapper {
        @InvocableVariable(label='Content Version Id')
        public Id contentVersionId;

        @InvocableVariable(label='Content Document Id')
        public Id contentDocumentId;
    }

    @InvocableMethod(
        label='Generate Justification PDF'
        description='Renders the emergency change justification answers as a PDF and attaches it to the record.'
    )
    public static List<ResponseWrapper> generatePdf(List<RequestWrapper> requests) {
        List<ResponseWrapper> responses = new List<ResponseWrapper>();
        List<ContentVersion> versionsToInsert = new List<ContentVersion>();

        for (RequestWrapper req : requests) {
            PageReference pdfPage = Page.ChangeJustificationPdf;
            pdfPage.getParameters().put('recId', String.valueOf(req.recordId));
            pdfPage.getParameters().put('issue', req.issueDescription);
            pdfPage.getParameters().put('startDate', req.issueStartDate);
            pdfPage.getParameters().put('changeNeeded', req.changeNeeded);
            pdfPage.getParameters().put('deployDate', req.deploymentDateTime);
            pdfPage.getParameters().put('outage', req.outageNeeded);
            pdfPage.getParameters().put('affected', req.affectedUsers);
            pdfPage.getParameters().put('urgency', req.urgencyReason);
            pdfPage.getParameters().put('risk', req.riskOfWaiting);
            pdfPage.getParameters().put('testing', req.testingApproval);
            pdfPage.getParameters().put('validation', req.postDeployValidation);

            Blob pdfBlob;
            if (Test.isRunningTest()) {
                pdfBlob = Blob.valueOf('Test PDF content');
            } else {
                pdfBlob = pdfPage.getContentAsPDF();
            }

            ContentVersion cv = new ContentVersion();
            cv.Title = 'Emergency Change Justification - ' + req.recordId;
            cv.PathOnClient = 'Emergency_Change_Justification_' + req.recordId + '.pdf';
            cv.VersionData = pdfBlob;
            cv.FirstPublishLocationId = req.recordId; // links the file directly to the record
            versionsToInsert.add(cv);
        }

        insert versionsToInsert;

        // Re-query to get the auto-created ContentDocumentId for each version
        Map<Id, ContentVersion> insertedVersions = new Map<Id, ContentVersion>(
            [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :versionsToInsert]
        );

        for (ContentVersion cv : versionsToInsert) {
            ResponseWrapper resp = new ResponseWrapper();
            resp.contentVersionId = cv.Id;
            resp.contentDocumentId = insertedVersions.get(cv.Id).ContentDocumentId;
            responses.add(resp);
        }

        return responses;
    }
}