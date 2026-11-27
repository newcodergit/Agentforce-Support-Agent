import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getCaseOrderDetails from '@salesforce/apex/CaseEscalationController.getCaseOrderDetails';
import approveManualRefund from '@salesforce/apex/CaseEscalationController.approveManualRefund';

export default class CaseEscalationPanel extends LightningElement {
    @api recordId;
    caseRecord;
    error;
    wiredResult;

    @wire(getCaseOrderDetails, { caseId: '$recordId' })
    wiredCase(result) {
        this.wiredResult = result;
        if (result.data) {
            this.caseRecord = result.data;
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error.body ? result.error.body.message : 'Unknown error';
            this.caseRecord = undefined;
        }
    }

    get hasOrder() {
        return this.caseRecord && this.caseRecord.Customer_Order__c;
    }

    

    get orderStatus() {
        return this.hasOrder ? this.caseRecord.Customer_Order__r.Status__c : '';
    }

    get orderName() {
        return this.hasOrder ? this.caseRecord.Customer_Order__r.Order_Number__c : '';
    }

    get orderAmount() {
        return this.hasOrder ? this.caseRecord.Customer_Order__r.Order_Amount__c : '';
    }

    get deliveryDate() {
        return this.hasOrder ? this.caseRecord.Customer_Order__r.Delivery_Date__c : '';
    }

    get isRefundDisabled() {
        return this.orderStatus === 'Refunded' || (this.caseRecord && this.caseRecord.Status === 'Closed');
    }

    async handleApproveRefund() {
        try {
            await approveManualRefund({
                caseId: this.recordId,
                orderId: this.caseRecord.Customer_Order__c
            });
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Manual refund approved and Case closed.',
                    variant: 'success'
                })
            );
            await refreshApex(this.wiredResult);
        } catch (err) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: err.body ? err.body.message : 'Failed to process refund.',
                    variant: 'error'
                })
            );
        }
    }
}