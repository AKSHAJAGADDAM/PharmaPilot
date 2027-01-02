/** Agent and Flow entry point for the consent check. Thin adapter over ConsentService. */
public with sharing class CheckConsentAction {

    public class Request {
        @InvocableVariable(label='HCP Id' description='Salesforce Id of the doctor (Person Account) the rep wants to contact' required=true)
        public Id hcpId;
        @InvocableVariable(label='Channel' description='Contact channel to check, for example Email or Phone' required=true)
        public String channel;
    }

    public class Response {
        @InvocableVariable(label='Decision' description='ALLOWED, BLOCKED or NEEDS_REVIEW')
        public String decision;
        @InvocableVariable(label='Reason Code' description='Machine-readable reason such as CONSENT_WITHDRAWN')
        public String reasonCode;
        @InvocableVariable(label='Message' description='Plain-language explanation that can be relayed to the rep')
        public String message;
        @InvocableVariable(label='Is Allowed' description='True only when the decision is ALLOWED')
        public Boolean isAllowed;
    }

    @InvocableMethod(label='Check HCP Consent'
        description='Checks whether an HCP has valid consent for a channel. Call this BEFORE suggesting or taking any outreach to an HCP.'
        category='PharmaPilot')
    public static List<Response> check(List<Request> requests) {
        List<ConsentService.Request> serviceRequests = new List<ConsentService.Request>();
        for (Request r : requests) {
            ConsentService.Request sr = new ConsentService.Request();
            sr.hcpId = r.hcpId;
            sr.channel = r.channel;
            serviceRequests.add(sr);
        }
        List<ConsentService.Result> results = ConsentService.check(serviceRequests, 'Agent');
        List<Response> responses = new List<Response>();
        for (ConsentService.Result res : results) {
            Response out = new Response();
            out.decision = res.decision;
            out.reasonCode = res.reasonCode;
            out.message = res.message;
            out.isAllowed = res.decision == ConsentService.ALLOWED;
            responses.add(out);
        }
        return responses;
    }
}
