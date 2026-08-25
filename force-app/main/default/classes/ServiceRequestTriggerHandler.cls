public inherited sharing class ServiceRequestTriggerHandler {
    public static void beforeInsert(List<Service_Request__c> requests) {
        for (Service_Request__c request : requests) {
            if (request.Request_Type__c == 'Technical') {
                request.Priority__c = 'High';
            } else if (request.Request_Type__c == 'Billing' || request.Request_Type__c == 'General') {
                request.Priority__c = 'Medium';
            }

            request.Status__c = 'New';
        }
    }
}
