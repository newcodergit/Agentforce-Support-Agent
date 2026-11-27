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
private class SupportActionsTest {

    @testSetup
    static void setupTestData() {
        List<Customer_Order__c> orders = new List<Customer_Order__c>{
            new Customer_Order__c(
                Order_Number__c = 'ORD-TEST-1',
                Status__c = 'Shipped',
                Order_Amount__c = 1200,
                Customer_Email__c = 'shipped@test.com'
            ),
            new Customer_Order__c(
                Order_Number__c = 'ORD-TEST-2',
                Status__c = 'Delivered',
                Order_Amount__c = 2500,
                Delivery_Date__c = Date.today().addDays(-5),
                Customer_Email__c = 'eligible@test.com'
            ),
            new Customer_Order__c(
                Order_Number__c = 'ORD-TEST-3',
                Status__c = 'Delivered',
                Order_Amount__c = 4000,
                Delivery_Date__c = Date.today().addDays(-20),
                Customer_Email__c = 'expired@test.com'
            )
        };
        insert orders;
    }

    @isTest
    static void testOrderStatusAction() {
        OrderStatusAction.OrderRequest validReq = new OrderStatusAction.OrderRequest();
        validReq.orderNumber = 'ORD-TEST-1';

        OrderStatusAction.OrderRequest invalidReq = new OrderStatusAction.OrderRequest();
        invalidReq.orderNumber = 'ORD-999';

        Test.startTest();
        List<OrderStatusAction.OrderResponse> results = OrderStatusAction.getOrderStatus(
            new List<OrderStatusAction.OrderRequest>{ validReq, invalidReq }
        );
        Test.stopTest();

        System.assertEquals(2, results.size());
        System.assertEquals(true, results[0].isFound);
        System.assertEquals('Shipped', results[0].status);
        System.assertEquals(false, results[1].isFound);
    }

    @isTest
    static void testRefundEligibilityAction() {
        RefundEligibilityAction.RefundRequest eligibleReq = new RefundEligibilityAction.RefundRequest();
        eligibleReq.orderNumber = 'ORD-TEST-2';
        eligibleReq.conversationSummary = 'Customer wants refund within return window.';

        RefundEligibilityAction.RefundRequest expiredReq = new RefundEligibilityAction.RefundRequest();
        expiredReq.orderNumber = 'ORD-TEST-3';
        expiredReq.conversationSummary = 'Customer insists on refund after 20 days.';

        RefundEligibilityAction.RefundRequest missingReq = new RefundEligibilityAction.RefundRequest();
        missingReq.orderNumber = 'ORD-MISSING';
        missingReq.conversationSummary = 'Invalid order check.';

        Test.startTest();
        List<RefundEligibilityAction.RefundResponse> results = RefundEligibilityAction.processRefund(
            new List<RefundEligibilityAction.RefundRequest>{ eligibleReq, expiredReq, missingReq }
        );
        Test.stopTest();

        System.assertEquals(true, results[0].isRefundApproved);
        Customer_Order__c updatedOrd = [SELECT Status__c FROM Customer_Order__c WHERE Order_Number__c = 'ORD-TEST-2'];
        System.assertEquals('Refunded', updatedOrd.Status__c);

        System.assertEquals(false, results[1].isRefundApproved);
        System.assertNotEquals(null, results[1].caseNumber);

        System.assertEquals(false, results[2].isRefundApproved);
    }
}