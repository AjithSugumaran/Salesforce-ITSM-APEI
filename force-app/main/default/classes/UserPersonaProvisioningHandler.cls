public class UserPersonaProvisioningHandler {

  
    private static final Set<String> COMMUNITY_LOGIN_PROFILE_NAMES = new Set<String>{
        'Apus Portal Users',
        'APEI Fulfiller'
    };

   
    private static final Integer PROVISIONING_BATCH_SCOPE = 200;

   
    public static void handleBeforeInsert(List<User> newUsers) {
        if (newUsers == null || newUsers.isEmpty()) {
            return;
        }
    }

    public static void handleAfterInsert(List<User> newUsers) {

        if (newUsers == null || newUsers.isEmpty()) {
            return;
        }

        Set<Id> profileIds = new Set<Id>();
        for (User usr : newUsers) {
            if (usr.ProfileId != null) {
                profileIds.add(usr.ProfileId);
            }
        }

        if (profileIds.isEmpty()) {
            return;
        }

        Map<Id, Profile> profileMap = new Map<Id, Profile>([
            SELECT Id, Name
            FROM Profile
            WHERE Id IN :profileIds
        ]);

        List<Id> communityUserIds = new List<Id>();
        List<Id> provisionUserIds = new List<Id>();

        for (User usr : newUsers) {
            if (usr.ProfileId == null || !profileMap.containsKey(usr.ProfileId)) {  continue;
            }
            provisionUserIds.add(usr.Id);

            Profile p = profileMap.get(usr.ProfileId);
            if (p != null && COMMUNITY_LOGIN_PROFILE_NAMES.contains(p.Name)) {
                communityUserIds.add(usr.Id);
            }
        }

       
        if (!communityUserIds.isEmpty()) {
            System.enqueueJob(new PersonAccountProvisioningQueueable(communityUserIds));
        }

        
        if (!provisionUserIds.isEmpty()) {
            Database.executeBatch(
                new UserPersonaProvisioningBatch(provisionUserIds, false),
                PROVISIONING_BATCH_SCOPE
            );
        }
    }

    public static void handleAfterUpdate(List<User> newUsers, Map<Id, User> oldMap) {

        if (newUsers == null || newUsers.isEmpty() || oldMap == null) {
            return;
        }

        Set<Id> userIdsToReprovision = new Set<Id>();

        for (User usr : newUsers) {
            User oldUser = oldMap.get(usr.Id);
            if (oldUser == null) {  continue;
            }

            Boolean profileChanged = usr.ProfileId != oldUser.ProfileId;
            Boolean reactivated = (usr.IsActive != oldUser.IsActive) && usr.IsActive;

            if (profileChanged || reactivated) {
                userIdsToReprovision.add(usr.Id);
            }
        }

        if (!userIdsToReprovision.isEmpty()) {
            Database.executeBatch(
                new UserPersonaProvisioningBatch(new List<Id>(userIdsToReprovision), true),
                PROVISIONING_BATCH_SCOPE
            );
        }
    }

   
    public static void provisionUsersByProfile(List<User> users) {

        if (users == null || users.isEmpty()) {
            return;
        }

        try {
            Set<Id> profileIds = new Set<Id>();
            for (User usr : users) {
                if (usr.ProfileId != null) {
                    profileIds.add(usr.ProfileId);
                }
            }

            if (profileIds.isEmpty()) {  return;
            }

            Map<Id, Profile> profileMap = new Map<Id, Profile>([
                SELECT Id, Name
                FROM Profile
                WHERE Id IN :profileIds
            ]);

            Set<String> profileNames = new Set<String>();
            for (Profile p : profileMap.values()) {
                if (String.isNotBlank(p.Name)) {
                    profileNames.add(p.Name);
                }
            }

            if (profileNames.isEmpty()) {
                return;
            }

            Map<String, User_Profile_Permission_Mapping__mdt> profileMappingMap = getProfileMappingByNames(profileNames);

            if (profileMappingMap.isEmpty()) {
                System.debug(LoggingLevel.WARN, 'No profile mappings found in custom metadata for: ' + profileNames);
                return;
            }

            Set<String> permissionSetNames = new Set<String>();
            Set<String> permissionSetGroupNames = new Set<String>();
            Set<String> roleNames = new Set<String>();

             for (User usr : users) { User_Profile_Permission_Mapping__mdt mapping = resolveMapping(usr, profileMap, profileMappingMap); if (mapping == null) { continue; } if (String.isNotBlank(mapping.Role_Name__c)) { roleNames.add(mapping.Role_Name__c); } if (String.isNotBlank(mapping.Permision_Set_Names__c)) { permissionSetNames.addAll(parseCommaSeparatedValues(mapping.Permision_Set_Names__c)); } if (String.isNotBlank(mapping.Permission_Set_Group_Names__c)) { permissionSetGroupNames.addAll(parseCommaSeparatedValues(mapping.Permission_Set_Group_Names__c)); } }

            Map<String, Id> roleNameToIdMap = getRoleIds(roleNames); Map<String, Id> permissionSetNameToIdMap = getPermissionSetIds(permissionSetNames); Map<String, Id> permissionSetGroupNameToIdMap = getPermissionSetGroupIds(permissionSetGroupNames); Set<Id> userIds = new Map<Id, User>(users).keySet(); ExistingAssignments existing = getExistingAssignments(userIds); List<User> usersToUpdate = new List<User>(); List<PermissionSetAssignment> permissionSetAssignments = new List<PermissionSetAssignment>(); List<PermissionSetAssignment> permissionSetGroupAssignments = new List<PermissionSetAssignment>();

            for (User usr : users) { User_Profile_Permission_Mapping__mdt mapping = resolveMapping(usr, profileMap, profileMappingMap); if (mapping == null) { continue; } if (String.isNotBlank(mapping.Role_Name__c) && roleNameToIdMap.containsKey(mapping.Role_Name__c)) { usersToUpdate.add(new User(Id = usr.Id, UserRoleId = roleNameToIdMap.get(mapping.Role_Name__c))); } if (String.isNotBlank(mapping.Permision_Set_Names__c)) { Set<Id> userExistingPS = existing.psByUser.containsKey(usr.Id) ? existing.psByUser.get(usr.Id) : new Set<Id>(); for (String psName : parseCommaSeparatedValues(mapping.Permision_Set_Names__c)) { if (!permissionSetNameToIdMap.containsKey(psName)) { continue; } Id psId = permissionSetNameToIdMap.get(psName); if (!userExistingPS.contains(psId)) { permissionSetAssignments.add(new PermissionSetAssignment( AssigneeId = usr.Id, PermissionSetId = psId )); } } } if (String.isNotBlank(mapping.Permission_Set_Group_Names__c)) { Set<Id> userExistingPSG = existing.psgByUser.containsKey(usr.Id) ? existing.psgByUser.get(usr.Id) : new Set<Id>(); for (String psgName : parseCommaSeparatedValues(mapping.Permission_Set_Group_Names__c)) { if (!permissionSetGroupNameToIdMap.containsKey(psgName)) { continue; } Id psgId = permissionSetGroupNameToIdMap.get(psgName); if (!userExistingPSG.contains(psgId)) { permissionSetGroupAssignments.add(new PermissionSetAssignment( AssigneeId = usr.Id, PermissionSetGroupId = psgId )); } } } }

            if (!usersToUpdate.isEmpty()) { logDmlResults('User Role Update', Database.update(usersToUpdate, false), usersToUpdate); } if (!permissionSetAssignments.isEmpty()) { logDmlResults('Permission Set Assignment', Database.insert(permissionSetAssignments, false), permissionSetAssignments); } if (!permissionSetGroupAssignments.isEmpty()) { logDmlResults('Permission Set Group Assignment', Database.insert(permissionSetGroupAssignments, false), permissionSetGroupAssignments); }

        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in provisionUsersByProfile: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack Trace: ' + e.getStackTraceString());
        }
    }

   
    public static void removeOldAssignments(List<User> users) {

        if (users == null || users.isEmpty()) {
            return;
        }

        try {
            Set<Id> userIds = new Map<Id, User>(users).keySet();

            Map<Id, List<PermissionSetAssignment>> userToPSAssignments = new Map<Id, List<PermissionSetAssignment>>();
            Map<Id, List<PermissionSetAssignment>> userToPSGAssignments = new Map<Id, List<PermissionSetAssignment>>();

            for (PermissionSetAssignment psa : [
                SELECT Id, AssigneeId, PermissionSetId, PermissionSetGroupId
                FROM PermissionSetAssignment
                WHERE AssigneeId IN :userIds
            ]) {
                if (psa.PermissionSetGroupId != null) {
                    if (!userToPSGAssignments.containsKey(psa.AssigneeId)) { userToPSGAssignments.put(psa.AssigneeId, new List<PermissionSetAssignment>());
                    }
                    userToPSGAssignments.get(psa.AssigneeId).add(psa);
                } else {
                    if (!userToPSAssignments.containsKey(psa.AssigneeId)) {
                        userToPSAssignments.put(psa.AssigneeId, new List<PermissionSetAssignment>());
                    }
                    userToPSAssignments.get(psa.AssigneeId).add(psa);
                }
            }

            Map<Id, List<PermissionSetLicenseAssign>> userToPSLAssignments = new Map<Id, List<PermissionSetLicenseAssign>>();
            for (PermissionSetLicenseAssign psla : [
                SELECT Id, AssigneeId
                FROM PermissionSetLicenseAssign
                WHERE AssigneeId IN :userIds
            ]) {
                if (!userToPSLAssignments.containsKey(psla.AssigneeId)) { userToPSLAssignments.put(psla.AssigneeId, new List<PermissionSetLicenseAssign>()); } userToPSLAssignments.get(psla.AssigneeId).add(psla); }

            List<PermissionSetAssignment> psToDelete = new List<PermissionSetAssignment>();
            List<PermissionSetAssignment> psgToDelete = new List<PermissionSetAssignment>();
            List<PermissionSetLicenseAssign> pslToDelete = new List<PermissionSetLicenseAssign>();

            for (Id userId : userIds) {
                if (userToPSAssignments.containsKey(userId)) {
                    psToDelete.addAll(userToPSAssignments.get(userId));
                }
                if (userToPSGAssignments.containsKey(userId)) { psgToDelete.addAll(userToPSGAssignments.get(userId));
                }
                if (userToPSLAssignments.containsKey(userId)) {  pslToDelete.addAll(userToPSLAssignments.get(userId));
                }
            }

            if (!psToDelete.isEmpty()) {
                logDmlResults('Permission Set Assignment Deletion', Database.delete(psToDelete, false), psToDelete);
            }
            if (!psgToDelete.isEmpty()) {  logDmlResults('Permission Set Group Assignment Deletion', Database.delete(psgToDelete, false), psgToDelete);
            }
            if (!pslToDelete.isEmpty()) {   logDmlResults('Permission Set License Assignment Deletion', Database.delete(pslToDelete, false), pslToDelete);
            }

        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in removeOldAssignments: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack Trace: ' + e.getStackTraceString());
        }
    }

    

    private static User_Profile_Permission_Mapping__mdt resolveMapping(
        User usr,
        Map<Id, Profile> profileMap,
        Map<String, User_Profile_Permission_Mapping__mdt> profileMappingMap
    ) {
        if (usr.ProfileId == null || !profileMap.containsKey(usr.ProfileId)) {
            return null;
        }
        String profileName = profileMap.get(usr.ProfileId).Name;
        if (String.isBlank(profileName) || !profileMappingMap.containsKey(profileName)) {
            return null;
        }
        return profileMappingMap.get(profileName);
    }

    private static Map<String, User_Profile_Permission_Mapping__mdt> getProfileMappingByNames(Set<String> profileNames) {
        Map<String, User_Profile_Permission_Mapping__mdt> result = new Map<String, User_Profile_Permission_Mapping__mdt>();
        if (profileNames == null || profileNames.isEmpty()) {
            return result;
        }
        try {
            for (User_Profile_Permission_Mapping__mdt mapping : [
                SELECT Id, Label, DeveloperName, Role_Name__c,
                       Permission_Set_Group_Names__c, Permision_Set_Names__c
                FROM User_Profile_Permission_Mapping__mdt
                WHERE Label IN :profileNames
            ]) {
                if (String.isNotBlank(mapping.Label)) {
                    result.put(mapping.Label, mapping);
                }
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error querying profile mapping metadata: ' + e.getMessage());
        }
        return result;
    }

    private static Map<String, Id> getRoleIds(Set<String> roleNames) { Map<String, Id> result = new Map<String, Id>(); if (roleNames == null || roleNames.isEmpty()) { return result; } try { for (UserRole role : [SELECT Id, Name FROM UserRole WHERE Name IN :roleNames]) { result.put(role.Name, role.Id); } logMissing('Roles', roleNames, result.keySet()); } catch (Exception e) { System.debug(LoggingLevel.ERROR, 'Error querying UserRole: ' + e.getMessage()); } return result; }

    private static Map<String, Id> getPermissionSetIds(Set<String> permissionSetNames) { Map<String, Id> result = new Map<String, Id>(); if (permissionSetNames == null || permissionSetNames.isEmpty()) { return result; } try { for (PermissionSet ps : [SELECT Id, Label FROM PermissionSet WHERE Label IN :permissionSetNames]) { result.put(ps.Label, ps.Id); } logMissing('Permission Sets', permissionSetNames, result.keySet()); } catch (Exception e) { System.debug(LoggingLevel.ERROR, 'Error querying PermissionSet: ' + e.getMessage()); } return result; }

    private static Map<String, Id> getPermissionSetGroupIds(Set<String> permissionSetGroupNames) { Map<String, Id> result = new Map<String, Id>(); if (permissionSetGroupNames == null || permissionSetGroupNames.isEmpty()) { return result; } try { for (PermissionSetGroup psg : [ SELECT Id, DeveloperName, MasterLabel FROM PermissionSetGroup WHERE DeveloperName IN :permissionSetGroupNames OR MasterLabel IN :permissionSetGroupNames ]) { if (permissionSetGroupNames.contains(psg.DeveloperName)) { result.put(psg.DeveloperName, psg.Id); } if (permissionSetGroupNames.contains(psg.MasterLabel)) { result.put(psg.MasterLabel, psg.Id); } } logMissing('Permission Set Groups', permissionSetGroupNames, result.keySet()); } catch (Exception e) { System.debug(LoggingLevel.ERROR, 'Error querying PermissionSetGroup: ' + e.getMessage()); } return result; }

    private static void logMissing(String label, Set<String> requested, Set<String> found) { Set<String> missing = new Set<String>(requested); missing.removeAll(found); if (!missing.isEmpty()) { System.debug(LoggingLevel.WARN, label + ' not found in org: ' + missing); } }

   
    private class ExistingAssignments { Map<Id, Set<Id>> psByUser = new Map<Id, Set<Id>>();   Map<Id, Set<Id>> psgByUser = new Map<Id, Set<Id>>();
    }

    private static ExistingAssignments getExistingAssignments(Set<Id> userIds) { ExistingAssignments result = new ExistingAssignments(); if (userIds == null || userIds.isEmpty()) { return result; } try { for (PermissionSetAssignment psa : [ SELECT AssigneeId, PermissionSetId, PermissionSetGroupId FROM PermissionSetAssignment WHERE AssigneeId IN :userIds ]) { if (psa.PermissionSetId != null) { if (!result.psByUser.containsKey(psa.AssigneeId)) { result.psByUser.put(psa.AssigneeId, new Set<Id>()); } result.psByUser.get(psa.AssigneeId).add(psa.PermissionSetId); } if (psa.PermissionSetGroupId != null) { if (!result.psgByUser.containsKey(psa.AssigneeId)) { result.psgByUser.put(psa.AssigneeId, new Set<Id>()); } result.psgByUser.get(psa.AssigneeId).add(psa.PermissionSetGroupId); } } } catch (Exception e) { System.debug(LoggingLevel.ERROR, 'Error querying existing PermissionSetAssignment: ' + e.getMessage()); } return result; }

    private static List<String> parseCommaSeparatedValues(String csvString) { List<String> values = new List<String>(); if (String.isBlank(csvString)) { return values; } for (String part : csvString.split(',')) { String trimmed = part.trim(); if (String.isNotBlank(trimmed)) { values.add(trimmed); } } return values; }

    private static void logDmlResults(String operation, List<Database.SaveResult> results, List<SObject> records) { for (Integer i = 0; i < results.size(); i++) { if (!results[i].isSuccess()) { System.debug(LoggingLevel.ERROR, operation + ' failed for record: ' + records[i]); for (Database.Error error : results[i].getErrors()) { System.debug(LoggingLevel.ERROR, 'Error: ' + error.getMessage() + ' Fields: ' + error.getFields()); } } } }

    private static void logDmlResults(String operation, List<Database.DeleteResult> results, List<SObject> records) {
        for (Integer i = 0; i < results.size(); i++) {
            if (!results[i].isSuccess()) {
                System.debug(LoggingLevel.ERROR, operation + ' failed for record: ' + records[i]);
                for (Database.Error error : results[i].getErrors()) {
                    System.debug(LoggingLevel.ERROR, 'Error: ' + error.getMessage() + ' Fields: ' + error.getFields());
                }
            }
        }
    }
}