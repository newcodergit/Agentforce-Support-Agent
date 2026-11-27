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
private class RefundEligibilityActionTest {

    @TestSetup
    static void setupData() {
        List<Customer_Order__c> orders = new List<Customer_Order__c>{
            new Customer_Order__c(
                Order_Number__c = 'ORD-102',
                Status__c = 'Delivered',
                Order_Amount__c = 2000,
                Delivery_Date__c = Date.today().addDays(-5)
            ),
            new Customer_Order__c(
                Order_Number__c = 'ORD-103',
                Status__c = 'Delivered',
                Order_Amount__c = 4999,
                Delivery_Date__c = Date.today().addDays(-25)
            )
        };
        insert orders;
    }

    @isTest
    static void testEligibleRefund() {
        RefundEligibilityAction.RefundRequest req = new RefundEligibilityAction.RefundRequest();
        req.orderNumber = 'ORD-102';
        req.conversationSummary = 'Damaged item';

        Test.startTest();
        List<RefundEligibilityAction.RefundResponse> responses = RefundEligibilityAction.processRefund(
            new List<RefundEligibilityAction.RefundRequest>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, responses.size(), 'Should return one response');
        Customer_Order__c updatedOrder = [SELECT Status__c FROM Customer_Order__c WHERE Order_Number__c = 'ORD-102'];
        System.assertEquals('Refunded', updatedOrder.Status__c, 'Eligible order should be marked Refunded');
    }

    @isTest
    static void testIneligibleRefundCreatesEscalationCase() {
        RefundEligibilityAction.RefundRequest req = new RefundEligibilityAction.RefundRequest();
        req.orderNumber = 'ORD-103';
        req.conversationSummary = 'Arrived late';

        Test.startTest();
        List<RefundEligibilityAction.RefundResponse> responses = RefundEligibilityAction.processRefund(
            new List<RefundEligibilityAction.RefundRequest>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, responses.size(), 'Should return one response');
        List<Case> escalatedCases = [SELECT Id, CaseNumber, Customer_Order__c FROM Case];
        System.assertEquals(1, escalatedCases.size(), 'An escalation Case should be created for out-of-window order');
    }

    @isTest
    static void testOrderNotFound() {
        RefundEligibilityAction.RefundRequest req = new RefundEligibilityAction.RefundRequest();
        req.orderNumber = 'ORD-999';
        req.conversationSummary = 'Wrong item';

        Test.startTest();
        List<RefundEligibilityAction.RefundResponse> responses = RefundEligibilityAction.processRefund(
            new List<RefundEligibilityAction.RefundRequest>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, responses.size(), 'Should return one response for missing order');
    }
}