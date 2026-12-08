public without sharing class IncidentTriggerHandler{
     public static void beforeUpdate(
        List<Incident> newIncidents,
        Map<Id, Incident> oldMap
    ){
        for(Incident newIncident : newIncidents){
            Incident oldIncident = oldMap.get(newIncident.Id);
 			if (newIncident.AssignedGroupId !=
                oldIncident.AssignedGroupId &&
                newIncident.AssignedGroupId != null){
 				newIncident.OwnerId = newIncident.AssignedGroupId;
            }
        }
    }
}