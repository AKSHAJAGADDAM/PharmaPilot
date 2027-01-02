/** All SOQL for consent checks lives here. Runs in user mode, so field and object security apply. */
public with sharing class ConsentSelector {

    /** Maps each HCP (Person Account) Id to its Individual Id. HCPs without an Individual are left out. */
    public static Map<Id, Id> individualIdsByAccount(Set<Id> accountIds) {
        Map<Id, Id> result = new Map<Id, Id>();
        if (accountIds == null || accountIds.isEmpty()) { return result; }
        for (Account a : [SELECT Id, PersonIndividualId FROM Account
                          WHERE Id IN :accountIds WITH USER_MODE]) {
            if (a.PersonIndividualId != null) { result.put(a.Id, a.PersonIndividualId); }
        }
        return result;
    }

    /** One query for all Individuals; groups the consent records by Individual Id. */
    public static Map<Id, List<ContactPointTypeConsent>> consentsByIndividual(Set<Id> individualIds) {
        Map<Id, List<ContactPointTypeConsent>> result = new Map<Id, List<ContactPointTypeConsent>>();
        if (individualIds == null || individualIds.isEmpty()) { return result; }
        for (ContactPointTypeConsent c : [SELECT Id, PartyId, ContactPointType, PrivacyConsentStatus,
                                                 EffectiveFrom, EffectiveTo
                                          FROM ContactPointTypeConsent
                                          WHERE PartyId IN :individualIds WITH USER_MODE]) {
            if (!result.containsKey(c.PartyId)) {
                result.put(c.PartyId, new List<ContactPointTypeConsent>());
            }
            result.get(c.PartyId).add(c);
        }
        return result;
    }
}
