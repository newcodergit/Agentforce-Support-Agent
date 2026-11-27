public with sharing class RefundEligibilityAction {

    public class RefundRequest {
        @InvocableVariable(label='Order Number' description='Order number requesting a refund' required=true)
        public String orderNumber;

        @InvocableVariable(label='Conversation Summary' description='Brief summary of why the customer wants a refund' required=true)
        public String conversationSummary;
    }

    public class RefundResponse {
        @InvocableVariable(label='Refund Approved' description='True if refund was automatically approved')
        public Boolean isRefundApproved;

        @InvocableVariable(label='Escalated Case Number' description='Case number if escalated to a human agent')
        public String caseNumber;

        @InvocableVariable(label='Resolution Message' description='Outcome message for the AI agent to share with the user')
        public String message;
    }

    @InvocableMethod(label='Process Order Refund' description='Checks 14-day refund eligibility, updates order to Refunded if eligible, or escalates to a Case if ineligible.')
    public static List<RefundResponse> processRefund(List<RefundRequest> requests) {
        List<RefundResponse> responses = new List<RefundResponse>();
        if (requests == null || requests.isEmpty()) {
            return responses;
        }

        Set<String> orderNumbers = new Set<String>();
        for (RefundRequest req : requests) {
            if (String.isNotBlank(req.orderNumber)) {
                orderNumbers.add(req.orderNumber.trim().toUpperCase());
            }
        }

        Map<String, Customer_Order__c> orderMap = new Map<String, Customer_Order__c>();
        if (!orderNumbers.isEmpty()) {
            for (Customer_Order__c ord : [
                SELECT Id, Order_Number__c, Status__c, Order_Amount__c, Delivery_Date__c, Customer_Email__c
                FROM Customer_Order__c
                WHERE Order_Number__c IN :orderNumbers
                WITH SECURITY_ENFORCED
            ]) {
                orderMap.put(ord.Order_Number__c.toUpperCase(), ord);
            }
        }

        List<Customer_Order__c> ordersToUpdate = new List<Customer_Order__c>();
        Map<Integer, Case> casesToInsertByIndex = new Map<Integer, Case>();
        Date todayDate = Date.today();

        for (Integer i = 0; i < requests.size(); i++) {
            RefundRequest req = requests[i];
            RefundResponse res = new RefundResponse();
            res.isRefundApproved = false;

            String key = String.isNotBlank(req.orderNumber) ? req.orderNumber.trim().toUpperCase() : '';
            if (!orderMap.containsKey(key)) {
                res.message = 'Order ' + req.orderNumber + ' was not found. Please verify the order number.';
                responses.add(res);
                continue;
            }

            Customer_Order__c ord = orderMap.get(key);
            Boolean isDelivered = (ord.Status__c == 'Delivered');
            Boolean withinWindow = (ord.Delivery_Date__c != null && ord.Delivery_Date__c.daysBetween(todayDate) <= 14);

            if (isDelivered && withinWindow) {
                ord.Status__c = 'Refunded';
                ordersToUpdate.add(ord);
                res.isRefundApproved = true;
                res.message = 'Refund approved for Order ' + ord.Order_Number__c +
                              ' (INR ' + ord.Order_Amount__c + '). Status updated to Refunded.';
            } else {
                String reason = !isDelivered
                    ? 'Order status is currently ' + ord.Status__c + ' (not Delivered).'
                    : 'Delivery date (' + String.valueOf(ord.Delivery_Date__c) + ') exceeds the 14-day return window.';

                Case escalationCase = new Case(
                    Subject = 'Refund Escalation: ' + ord.Order_Number__c,
                    Status = 'New',
                    Priority = 'High',
                    Origin = 'Web',
                    SuppliedEmail = ord.Customer_Email__c,
                    Customer_Order__c = ord.Id,
                    Description = 'Escalation Reason: ' + reason + '\n\nAI Chat Summary:\n' + req.conversationSummary
                );
                casesToInsertByIndex.put(i, escalationCase);
                res.message = 'Order ' + ord.Order_Number__c + ' does not qualify for auto-refund (' + reason + ').';
            }
            responses.add(res);
        }

        if (!ordersToUpdate.isEmpty()) {
            update ordersToUpdate;
        }

        if (!casesToInsertByIndex.isEmpty()) {
            List<Case> casesToInsert = casesToInsertByIndex.values();
            insert casesToInsert;

            Set<Id> insertedCaseIds = new Set<Id>();
            for (Case c : casesToInsert) {
                insertedCaseIds.add(c.Id);
            }

            Map<Id, Case> queriedCases = new Map<Id, Case>([
                SELECT Id, CaseNumber FROM Case WHERE Id IN :insertedCaseIds
            ]);

            for (Integer idx : casesToInsertByIndex.keySet()) {
                Id cId = casesToInsertByIndex.get(idx).Id;
                String cNum = queriedCases.containsKey(cId) ? queriedCases.get(cId).CaseNumber : '';
                responses[idx].caseNumber = cNum;
                responses[idx].message += ' Escalated to human support under Case #' + cNum + '.';
            }
        }

        return responses;
    }
}