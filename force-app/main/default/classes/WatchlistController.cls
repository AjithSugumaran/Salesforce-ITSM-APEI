/**
 * Apex controller for Watchlist LWC.
 * Persists watchers on Watchlist__c (Incident__c + Watchlist_User__c / Watchlist_Email__c).
 */
public without sharing class WatchlistController {

    private static final Set<String> COMMUNITY_USER_TYPES = new Set<String>{
        'CspLitePortal', 'CustomerSuccess', 'PowerCustomerSuccess', 'Guest',
        'PowerPartner', 'CustomerCommunity', 'CustomerCommunityPlus', 'Partner'
    };

    @AuraEnabled(cacheable=true)
    public static List<WatchlistEntry> getWatchlist(Id recordId) {
        if (recordId == null) {
            return new List<WatchlistEntry>();
        }
        Schema.SObjectType objectType = recordId.getSObjectType();

    List<Watchlist__c> entries;

    if (objectType == Case.SObjectType) {

        entries = [
            SELECT Id,
                   Watchlist_User__c,
                   Watchlist_User__r.Name,
                   Watchlist_User__r.Email,
                   Watchlist_User__r.UserType,
                   Watchlist_Email__c,
                   User_Email__c,
                   Active__c
            FROM Watchlist__c
            WHERE Case__c = :recordId
            AND Active__c = true
            LIMIT 500
        ];

    } else if (objectType == Incident.SObjectType) {

        entries = [
            SELECT Id,
                   Watchlist_User__c,
                   Watchlist_User__r.Name,
                   Watchlist_User__r.Email,
                   Watchlist_User__r.UserType,
                   Watchlist_Email__c,
                   User_Email__c,
                   Active__c
            FROM Watchlist__c
            WHERE Incident__c = :recordId
            AND Active__c = true
            LIMIT 500
        ];
    }

        List<WatchlistEntry> result = new List<WatchlistEntry>();
        for (Watchlist__c entry : entries) {
            String name;
            String email;
            Boolean isCommunity = false;

            if (entry.Watchlist_User__c != null) {
                name = entry.Watchlist_User__r.Name;
                email = String.isNotBlank(entry.User_Email__c)
                    ? entry.User_Email__c
                    : entry.Watchlist_User__r.Email;
                isCommunity = isCommunityUserType(entry.Watchlist_User__r.UserType);
            } else if (String.isNotBlank(entry.Watchlist_Email__c)) {
                name = entry.Watchlist_Email__c;
                email = entry.Watchlist_Email__c;
            } else {
                continue;
            }

            result.add(new WatchlistEntry(entry.Id, name, email, isCommunity));
        }
        return result;
    }

    @AuraEnabled(cacheable=false)
    public static List<WatchlistEntry> searchUsers(String searchTerm) {
        if (String.isBlank(searchTerm)) {
            return new List<WatchlistEntry>();
        }
        String term = '%' + searchTerm.trim() + '%';
        List<User> users = [
            SELECT Id, Name, Email, UserType
            FROM User
            WHERE (Name LIKE :term OR Email LIKE :term)
            AND IsActive = true
            LIMIT 20
        ];
        List<WatchlistEntry> result = new List<WatchlistEntry>();
        for (User u : users) {
            result.add(new WatchlistEntry(u.Id, u.Name, u.Email, isCommunityUserType(u.UserType)));
        }
        return result;
    }

    @AuraEnabled
    public static String createSubscription(
        Id recordId,
        Id subscriberUserId
    ) {

        if (recordId == null) {
            throw new AuraHandledException('Record ID is required.');
        }

        if (subscriberUserId == null) {
            throw new AuraHandledException('User ID is required.');
        }

        Schema.SObjectType objectType = recordId.getSObjectType();

        List<Watchlist__c> existing;

        if (objectType == Case.SObjectType) {

            existing = [
                SELECT Id
                FROM Watchlist__c
                WHERE Case__c = :recordId
                AND Watchlist_User__c = :subscriberUserId
                AND Active__c = true
                LIMIT 1
            ];

        } else if (objectType == Incident.SObjectType) {

            existing = [
                SELECT Id
                FROM Watchlist__c
                WHERE Incident__c = :recordId
                AND Watchlist_User__c = :subscriberUserId
                AND Active__c = true
                LIMIT 1
            ];

        } else {
            throw new AuraHandledException(
                'Watchlist is not supported for this record type.'
            );
        }

        if (!existing.isEmpty()) {
            throw new AuraHandledException(
                'This user is already on the watchlist for this record.'
            );
        }

        Watchlist__c entry = new Watchlist__c(
            Watchlist_User__c = subscriberUserId,
            Active__c = true
        );

        if (objectType == Case.SObjectType) {
            entry.Case__c = recordId;
        } else {
            entry.Incident__c = recordId;
        }

        try {
            insert entry;
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }

        return entry.Id;
    }

    
    @AuraEnabled
    public static void deleteSubscription(Id recordId, Id subscriptionId) {
        if (recordId == null || subscriptionId == null) {
            throw new AuraHandledException('Record ID and subscription ID are required.');
        }
        List<Watchlist__c> entries = [
            SELECT Id
			FROM Watchlist__c
			WHERE Id = :subscriptionId
			AND (
    		Incident__c = :recordId
    		OR Case__c = :recordId
			)
			LIMIT 1
        ];
        if (entries.isEmpty()) {
            throw new AuraHandledException('Watchlist entry not found or access denied.');
        }
        delete entries;
    }

    private static Boolean isCommunityUserType(String userType) {
        return userType != null && COMMUNITY_USER_TYPES.contains(userType);
    }

    public class WatchlistEntry {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public String email;
        @AuraEnabled public Boolean isCommunityUser;

        public WatchlistEntry(String id, String name, String email, Boolean isCommunityUser) {
            this.id = id;
            this.name = name;
            this.email = email;
            this.isCommunityUser = isCommunityUser;
        }
    }
}