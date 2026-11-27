public with sharing class CaseEscalationController {
    
    @AuraEnabled(cacheable=true)
    public static Case getCaseOrderDetails(Id caseId) {
        return [
            SELECT Id, CaseNumber, Subject, Description, Status, Priority,
                   Customer_Order__c,
                   Customer_Order__r.Order_Number__c,
                   Customer_Order__r.Status__c,
                   Customer_Order__r.Order_Amount__c,
                   Customer_Order__r.Delivery_Date__c
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];
    }

    @AuraEnabled
    public static void approveManualRefund(Id caseId, Id orderId) {
        if (orderId != null) {
            Customer_Order__c ord = new Customer_Order__c(
                Id = orderId,
                Status__c = 'Refunded'
            );
            update ord;
        }
        
        Case c = new Case(
            Id = caseId,
            Status = 'Closed'
        );
        update c;
    }
}