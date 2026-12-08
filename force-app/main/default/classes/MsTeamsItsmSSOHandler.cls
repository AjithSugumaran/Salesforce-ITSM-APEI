global class MsTeamsItsmSSOHandler implements Auth.RegistrationHandler {
 global boolean canCreateUser(Auth.UserData data) {
 return false;
 }
 /**
 * Return the existing User - A required method to implement the Handler
Interface
 *
 * @param portalId - Id of the Community
 * @param data - Auth Provider user data describing the User to create
 *
None
 * @return User based on username mapping
 **/
 global User createUser(Id portalId, Auth.UserData data) {
 System.debug('CreateUser called for: ' + data.email);
 String loginValue = data.email;
 if (String.isBlank(loginValue)) {
 return null;
 }
 List<User> users = [
 SELECT Id, Teams_email__c
 FROM User
 WHERE isActive=True and Teams_email__c = :loginValue
 LIMIT 1
 ];
 if (users.isEmpty()) {
 System.debug('No users found with the microsoft email id');
 return null;
 }
        if ( users.size() != 1){
            return null;
        }
 System.debug('Mapped Salesforce user' + users[0]);
 return users[0];
 }
 /**
 * runs when Salesforce finds a matching user
 *
 * @param userId - Id of the User
 * @param Id - Id of the Community
 * @param data - Auth Provider user data describing the User to create
 **/
 global void updateUser(Id userId, Id portalId, Auth.UserData data) {
 System.debug('Inside update user: ' + data);
 }
}