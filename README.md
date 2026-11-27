# Autonomous Customer Support Agent (Salesforce Agentforce)

An end-to-end autonomous AI customer support solution built with **Salesforce Agentforce**, **Custom Invocable Apex**, and **Lightning Web Components (LWC)**. The agent handles real-time order tracking, enforces a 14-day refund eligibility policy, auto-escalates out-of-policy requests into high-priority Cases, and equips human support reps with a one-click manual override LWC panel.

## Key Features
- **Intelligent Subagent Routing:** Configured `Agent Router` with dedicated `Order Inquiries` and `Refund and Escalation` subagents for grounded, hallucination-free responses.
- **Real-Time Order Tracking (`OrderStatusAction`):** Custom `@InvocableMethod` Apex action querying `Customer_Order__c` with `WITH SECURITY_ENFORCED` to fetch live order status, amount, and delivery dates.
- **Automated Policy Enforcement & Escalation (`RefundEligibilityAction`):** Automatically approves refunds within the 14-day delivery window; for out-of-window orders, generates a linked high-priority **Case** containing an AI-generated chat summary.
- **Human-in-the-Loop LWC Panel (`caseEscalationPanel`):** Embedded on the Case Record Page to display AI escalation context, linked order details, and a one-click **Approve Manual Refund & Close Case** action.

## Architecture Flow
[![Architecture Diagram](https://app.eraser.io/api/render/workspace-image?workspaceId=uDnsQDuCbr2ZFwLMQxAR&diagram=C0hvW2BOE-u7iVhbrO6G)](https://app.eraser.io/workspace/uDnsQDuCbr2ZFwLMQxAR?diagram=C0hvW2BOE-u7iVhbrO6G)


## Tech Stack
- **Platform:** Salesforce Agentforce, Salesforce DX (CLI)
- **Backend:** Apex (`@InvocableMethod`, `@AuraEnabled`, SOQL with `WITH SECURITY_ENFORCED`)
- **Frontend:** Lightning Web Components (LWC), SLDS, Wire Service, `refreshApex`
- **Testing:** Apex Unit Tests (`@isTest`, `@TestSetup`)

## Apex Test Coverage (98% Org-Wide)
| Apex Class | Code Coverage |
| :--- | :---: |
| `OrderStatusAction` | 100% |
| `CaseEscalationController` | 100% |
| `RefundEligibilityAction` | 97% |
| **Org-Wide Coverage** | **98%** |

## Project Structure
- `force-app/main/default/classes/` — Invocable Apex actions, LWC controller, and unit test classes
- `force-app/main/default/lwc/caseEscalationPanel/` — Lightning Web Component for Case Record Page manual override

## How to Deploy
```bash
sf org login web --alias my-agentforce-org
sf project deploy start --target-org my-agentforce-org
sf apex run test --tests OrderStatusActionTest CaseEscalationControllerTest RefundEligibilityActionTest --code-coverage --result-format human
```
