/*==================================================
@Class Name : SiteBannerController
@Description: Supplies the active Site Banner configuration to the siteBanner LWC.
              Returns the first active Site_Banner__mdt record so the banner can be
              rendered in the portal based on custom metadata.
==================================================*/
public with sharing class SiteBannerController {

    /*==================================================
    @Method Name : getActiveBanner
    @Description: Returns the first active Site Banner metadata record, or null when
                 none is marked Active. Cacheable so the LWC can use it with @wire.
    ==================================================*/
    @AuraEnabled(cacheable=true)
    public static Site_Banner__mdt getActiveBanner() {
        List<Site_Banner__mdt> banners = [
            SELECT MasterLabel, Active__c, Banner_Header__c, Banner_Description__c, Banner_Background__c,
                   Display_Button__c, Banner_Button_Label__c, Banner_Button_URL__c
            FROM Site_Banner__mdt
            WHERE Active__c = true
            ORDER BY MasterLabel
            LIMIT 1
        ];
        return banners.isEmpty() ? null : banners[0];
    }
}