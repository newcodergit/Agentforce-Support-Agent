public with sharing class OrderStatusAction {

    public class OrderRequest {
        @InvocableVariable(label='Order Number' description='The unique order number like ORD-101' required=true)
        public String orderNumber;
    }

    public class OrderResponse {
        @InvocableVariable(label='Is Found' description='True if order exists in database')
        public Boolean isFound;

        @InvocableVariable(label='Status' description='Current delivery status of the order')
        public String status;

        @InvocableVariable(label='Order Amount' description='Total order value')
        public Decimal orderAmount;

        @InvocableVariable(label='Delivery Date' description='Date when order was delivered, if applicable')
        public Date deliveryDate;

        @InvocableVariable(label='Message' description='Human-readable summary for the AI agent')
        public String message;
    }

    @InvocableMethod(label='Check Order Status' description='Fetches current status, amount, and delivery date for a given Order Number.')
    public static List<OrderResponse> getOrderStatus(List<OrderRequest> requests) {
        List<OrderResponse> responses = new List<OrderResponse>();
        if (requests == null || requests.isEmpty()) {
            return responses;
        }

        Set<String> orderNumbers = new Set<String>();
        for (OrderRequest req : requests) {
            if (String.isNotBlank(req.orderNumber)) {
                orderNumbers.add(req.orderNumber.trim().toUpperCase());
            }
        }

        Map<String, Customer_Order__c> orderMap = new Map<String, Customer_Order__c>();
        if (!orderNumbers.isEmpty()) {
            for (Customer_Order__c ord : [
                SELECT Id, Name, Order_Number__c, Status__c, Order_Amount__c, Delivery_Date__c
                FROM Customer_Order__c
                WHERE Order_Number__c IN :orderNumbers
                WITH SECURITY_ENFORCED
            ]) {
                orderMap.put(ord.Order_Number__c.toUpperCase(), ord);
            }
        }

        for (OrderRequest req : requests) {
            OrderResponse res = new OrderResponse();
            String key = String.isNotBlank(req.orderNumber) ? req.orderNumber.trim().toUpperCase() : '';

            if (orderMap.containsKey(key)) {
                Customer_Order__c ord = orderMap.get(key);
                res.isFound = true;
                res.status = ord.Status__c;
                res.orderAmount = ord.Order_Amount__c;
                res.deliveryDate = ord.Delivery_Date__c;
                res.message = 'Order ' + ord.Order_Number__c + ' is currently ' + ord.Status__c +
                              ' (Amount: INR ' + ord.Order_Amount__c + ').';
            } else {
                res.isFound = false;
                res.message = 'No order found matching order number: ' + req.orderNumber;
            }
            responses.add(res);
        }

        return responses;
    }
}