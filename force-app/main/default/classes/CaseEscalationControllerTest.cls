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
private class CaseEscalationControllerTest {

    @TestSetup
    static void setupData() {
        Customer_Order__c ord = new Customer_Order__c(
            Order_Number__c = 'ORD-103',
            Status__c = 'Delivered',
            Order_Amount__c = 4999,
            Delivery_Date__c = Date.today().addDays(-20)
        );
        insert ord;

        Case c = new Case(
            Subject = 'Refund Escalation - ORD-103',
            Description = 'Order delivered outside 14-day return window.',
            Status = 'New',
            Priority = 'High',
            Customer_Order__c = ord.Id
        );
        insert c;
    }

    @isTest
    static void testGetCaseOrderDetails() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        Case result = CaseEscalationController.getCaseOrderDetails(testCase.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Case record should be returned');
        System.assertEquals('ORD-103', result.Customer_Order__r.Order_Number__c, 'Linked order number should match');
        System.assertEquals(4999, result.Customer_Order__r.Order_Amount__c, 'Order amount should match');
    }

    @isTest
    static void testApproveManualRefund() {
        Case testCase = [SELECT Id, Customer_Order__c FROM Case LIMIT 1];

        Test.startTest();
        CaseEscalationController.approveManualRefund(testCase.Id, testCase.Customer_Order__c);
        Test.stopTest();

        Case updatedCase = [SELECT Status FROM Case WHERE Id = :testCase.Id];
        Customer_Order__c updatedOrder = [SELECT Status__c FROM Customer_Order__c WHERE Id = :testCase.Customer_Order__c];

        System.assertEquals('Closed', updatedCase.Status, 'Case status should be updated to Closed');
        System.assertEquals('Refunded', updatedOrder.Status__c, 'Order status should be updated to Refunded');
    }
}