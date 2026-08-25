public with sharing class ServiceRequestTriggerHandler {
    public static void beforeInsert(List<Service_Request__c> requests) {
        for (Service_Request__c request : requests) {
            request.Priority__c = request.Request_Type__c == 'Technical' ? 'High' : 'Medium';
            request.Status__c = 'New';
        }
    }
}
