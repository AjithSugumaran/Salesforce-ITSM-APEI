/**
 * Apex controller for the caseCommentCount LWC. Counts Chatter feed items (posts) on the case.
 */
public with sharing class CaseCommentCountController {

    @AuraEnabled(cacheable=true)
    public static Integer getCommentCount(Id caseId) {
        if (caseId == null) {
            return 0;
        }
        return [SELECT COUNT() FROM FeedItem WHERE ParentId = :caseId];
    }
}