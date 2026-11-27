/**
 * This class contains unit tests for validating the behavior of Apex classes
 * and triggers.
 *
 * Unit tests are class methods that verify whether a particular piece
 * of code is working properly. Unit test methods take no arguments,
 * commit no data to the database, and are flagged with the testMethod
 * keyword in the method definition.
 *
 * All test methods in an org are executed whenever Apex code is deployed
 * to a production org to confirm correctness, ensure code
 * coverage, and prevent regressions. All Apex classes are
 * required to have at least 75% code coverage in order to be deployed
 * to a production org. In addition, all triggers must have some code coverage.
 * 
 * The @isTest class annotation indicates this class only contains test
 * methods. Classes defined with the @isTest annotation do not count against
 * the org size limit for all Apex scripts.
 *
 * See the Apex Language Reference for more information about Testing and Code Coverage.
 */
@isTest
private class OrderStatusActionTest {

    @TestSetup
    static void setupData() {
        Customer_Order__c ord = new Customer_Order__c(
            Order_Number__c = 'ORD-101',
            Status__c = 'Shipped',
            Order_Amount__c = 1500,
            Delivery_Date__c = Date.today().addDays(-2)
        );
        insert ord;
    }

    @isTest
    static void testGetOrderStatusFound() {
        OrderStatusAction.OrderRequest req = new OrderStatusAction.OrderRequest();
        req.orderNumber = 'ord-101';

        Test.startTest();
        List<OrderStatusAction.OrderResponse> responses = OrderStatusAction.getOrderStatus(
            new List<OrderStatusAction.OrderRequest>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, responses.size(), 'Should return one response');
        System.assertEquals(true, responses[0].isFound, 'Order should be found');
        System.assertEquals('Shipped', responses[0].status, 'Status should match');
        System.assertEquals(1500, responses[0].orderAmount, 'Amount should match');
        System.assert(responses[0].message.contains('ORD-101'), 'Message should include order number');
    }

    @isTest
    static void testGetOrderStatusNotFound() {
        OrderStatusAction.OrderRequest req = new OrderStatusAction.OrderRequest();
        req.orderNumber = 'ORD-999';

        Test.startTest();
        List<OrderStatusAction.OrderResponse> responses = OrderStatusAction.getOrderStatus(
            new List<OrderStatusAction.OrderRequest>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, responses.size(), 'Should return one response');
        System.assertEquals(false, responses[0].isFound, 'Order should not be found');
        System.assert(responses[0].message.contains('No order found'), 'Should return not found message');
    }

    @isTest
    static void testGetOrderStatusEmptyInput() {
        Test.startTest();
        List<OrderStatusAction.OrderResponse> nullResp = OrderStatusAction.getOrderStatus(null);
        List<OrderStatusAction.OrderResponse> emptyResp = OrderStatusAction.getOrderStatus(
            new List<OrderStatusAction.OrderRequest>()
        );
        Test.stopTest();

        System.assertEquals(0, nullResp.size(), 'Null input should return empty list');
        System.assertEquals(0, emptyResp.size(), 'Empty input should return empty list');
    }
}