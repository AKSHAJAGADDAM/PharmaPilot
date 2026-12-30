/**
 * Generates 100% synthetic demo data for PharmaPilot.
 * Run:     sf apex run --file scripts/apex/seed.apex --target-org <alias>
 * Remove:  sf apex run --file scripts/apex/cleanup.apex --target-org <alias>
 * Everything created here is marked (Synthetic_Data__c, 'PP ' name prefix or 'PP-' product code)
 * so cleanup() removes only these records and never touches other data in the org.
 */
public with sharing class SeedData {

    private static final Integer BULK_DOCTORS = 40;
    private static final Integer VISIT_COUNT = 500;
    private static final Integer CONTENT_COUNT = 100;

    private static final List<String> FIRST = new List<String>{
        'Aarav','Meera','Rohan','Ananya','Vikram','Kavya','Arjun','Isha','Karan','Neha',
        'Sanjay','Divya','Rahul','Pooja','Amit','Sneha','Nikhil','Tara','Manish','Riya'};
    private static final List<String> LAST = new List<String>{
        'Sharma','Reddy','Patel','Iyer','Nair','Gupta','Mehta','Rao','Kulkarni','Das','Singh','Menon'};
    private static final List<String> SPECIALTIES = new List<String>{
        'Cardiology','Oncology','Neurology','Endocrinology','Dermatology','General Practice'};
    private static final List<String> TERRITORIES = new List<String>{'North','South','East','West','Central'};
    private static final List<String> PRODUCT_NAMES = new List<String>{
        'Cardivex','Oncora','Neuroplex','Endoglyn','Dermaclear','Generalis'};
    private static final List<String> DOC_TYPES = new List<String>{
        'Clinical Summary','Dosing Guide','Patient Leaflet','Safety Update','Efficacy Brief','Brochure'};
    private static final List<String> CHANNEL_SETS = new List<String>{
        'Email;Web','Email;Phone;In Person','In Person;Video','Email','Phone;In Person'};
    private static final List<String> VISIT_CHANNELS = new List<String>{'In Person','Phone','Video','Email'};
    private static final List<String> PRIORITIES = new List<String>{'High','Medium','Low'};

    // Ten named edge-case doctors used by the consent tests and the demo
    private static final List<String> EDGE_LABELS = new List<String>{
        'A Valid Email','B Opted Out Phone','C Expired Email','D No Consent','E Conflicting Email',
        'F Email Only','G Expires Today','H Pending Phone','I Starts Tomorrow','J Opt Out Pending Phone'};

    public static void seed() {
        Id personRt = [SELECT Id FROM RecordType
                       WHERE SobjectType = 'Account' AND IsPersonType = true LIMIT 1].Id;

        // 1. Individuals (consent attaches to Individual) and Person Account doctors
        Integer total = EDGE_LABELS.size() + BULK_DOCTORS;
        List<Individual> inds = new List<Individual>();
        for (Integer i = 0; i < total; i++) {
            Boolean edge = i < EDGE_LABELS.size();
            inds.add(new Individual(
                FirstName = edge ? 'Edge' : FIRST[Math.mod(i, FIRST.size())],
                LastName  = edge ? EDGE_LABELS[i] : LAST[Math.mod(i * 3, LAST.size())] + '-' + i));
        }
        insert inds;

        List<Account> accs = new List<Account>();
        for (Integer i = 0; i < total; i++) {
            accs.add(new Account(
                RecordTypeId = personRt,
                FirstName = inds[i].FirstName,
                LastName = inds[i].LastName,
                PersonIndividualId = inds[i].Id,
                Specialty__c = SPECIALTIES[Math.mod(i, SPECIALTIES.size())],
                Territory__c = TERRITORIES[Math.mod(i, TERRITORIES.size())],
                Synthetic_Data__c = true));
        }
        insert accs;

        // 2. Consent records
        Datetime now = Datetime.now();
        Datetime past = now.addDays(-200);
        Datetime future = now.addDays(300);
        Datetime endYesterday = Datetime.newInstance(Date.today().addDays(-1), Time.newInstance(23, 59, 59, 0));
        Datetime endToday = Datetime.newInstance(Date.today(), Time.newInstance(23, 59, 59, 0));

        List<ContactPointTypeConsent> consents = new List<ContactPointTypeConsent>();
        consents.add(consent(inds[0].Id, 'Email', 'Opt In', past, future));                      // A allowed
        consents.add(consent(inds[1].Id, 'Phone', 'Opt Out', past, null));                       // B withdrawn
        consents.add(consent(inds[2].Id, 'Email', 'Opt In', past.addDays(-300), endYesterday));  // C expired
        // D: no records on purpose                                                             // D missing
        consents.add(consent(inds[4].Id, 'Email', 'Opt In', past, future));                      // E conflict
        consents.add(consent(inds[4].Id, 'Email', 'Opt Out', now.addDays(-10), null));
        consents.add(consent(inds[5].Id, 'Email', 'Opt In', past, future));                      // F channel isolation
        consents.add(consent(inds[6].Id, 'Email', 'Opt In', past, endToday));                    // G boundary
        consents.add(consent(inds[7].Id, 'Phone', 'Opt In Pending', now.addDays(-2), null));     // H pending
        consents.add(consent(inds[8].Id, 'Email', 'Opt In', now.addDays(1), future));            // I not yet effective
        consents.add(consent(inds[9].Id, 'Phone', 'Opt Out Pending', now.addDays(-1), null));    // J opt-out pending

        for (Integer i = EDGE_LABELS.size(); i < total; i++) {
            Id party = inds[i].Id;
            Integer pattern = Math.mod(i, 5);
            if (pattern == 0) {
                consents.add(consent(party, 'Email', 'Opt In', past, future));
                consents.add(consent(party, 'Phone', 'Opt In', past, future));
            } else if (pattern == 1) {
                consents.add(consent(party, 'Email', 'Opt In', past, future));
            } else if (pattern == 2) {
                consents.add(consent(party, 'Email', 'Opt In', past, future));
                consents.add(consent(party, 'Phone', 'Opt Out', past, null));
            } else if (pattern == 3) {
                consents.add(consent(party, 'Email', 'Opt In', past.addDays(-300), now.addDays(-5)));
            } // pattern 4: no consent records
        }
        insert consents;

        // 3. Products
        List<Product2> prods = new List<Product2>();
        for (Integer i = 0; i < PRODUCT_NAMES.size(); i++) {
            prods.add(new Product2(Name = PRODUCT_NAMES[i], ProductCode = 'PP-' + (i + 1),
                                   IsActive = true, Description = 'Synthetic product for PharmaPilot demo'));
        }
        insert prods;

        // 4. Approved content (mix of approved, draft, retired and approved-but-expired)
        List<Content__c> contents = new List<Content__c>();
        for (Integer i = 0; i < CONTENT_COUNT; i++) {
            Integer p = Math.mod(i, prods.size());
            Integer m = Math.mod(i, 10);
            String status = 'Approved';
            Date approved = Date.today().addDays(-120);
            Date expiry = Date.today().addDays(90 + i);
            if (m == 6 || m == 7) { status = 'Draft'; approved = null; expiry = null; }
            else if (m == 8)      { status = 'Retired'; expiry = Date.today().addDays(-30); }
            else if (m == 9)      { expiry = Date.today().addDays(-1); }   // approved but expired
            contents.add(new Content__c(
                Name = 'PP ' + PRODUCT_NAMES[p] + ' ' + DOC_TYPES[Math.mod(i, DOC_TYPES.size())] + ' v' + (i + 1),
                Product__c = prods[p].Id,
                Specialty__c = SPECIALTIES[p],
                Approval_Status__c = status,
                Approved_Date__c = approved,
                Expiry_Date__c = expiry,
                Allowed_Channels__c = CHANNEL_SETS[Math.mod(i, CHANNEL_SETS.size())],
                Summary__c = 'Synthetic content item for demo and testing.'));
        }
        insert contents;

        // 5. Account plans (one per doctor)
        List<Account_Plan__c> plans = new List<Account_Plan__c>();
        for (Integer i = 0; i < total; i++) {
            Integer p = Math.mod(i, prods.size());
            plans.add(new Account_Plan__c(
                HCP__c = accs[i].Id,
                Objective__c = 'Increase awareness of ' + PRODUCT_NAMES[p],
                Priority__c = PRIORITIES[Math.mod(i, PRIORITIES.size())],
                Status__c = 'Active',
                Start_Date__c = Date.today().addDays(-60),
                End_Date__c = Date.today().addDays(120),
                Focus_Product__c = prods[p].Id));
        }
        insert plans;

        // 6. Visits. Status values are discovered from the org because the picklist is restricted.
        List<String> allStatuses = new List<String>();
        for (Schema.PicklistEntry e : Visit.Status.getDescribe().getPicklistValues()) {
            if (e.isActive()) { allStatuses.add(e.getValue()); }
        }
        System.debug('VISIT STATUS VALUES: ' + allStatuses);
        String pastStatus = pickStatus(allStatuses, new List<String>{'complet', 'done', 'finish', 'closed'});
        String futureStatus = pickStatus(allStatuses, new List<String>{'plan', 'schedul', 'new', 'open'});
        System.debug('Using past status: ' + pastStatus + ' | future status: ' + futureStatus);
         // 6a. Visits require a Place, so create synthetic clinic Locations (one per territory)
        String locType = firstActiveValue(Schema.Location.LocationType);
        List<Schema.Location> locs = new List<Schema.Location>();
        for (String t : TERRITORIES) {
            locs.add(new Schema.Location(Name = 'PP Clinic ' + t, LocationType = locType));
        }
        insert locs;
        List<User> reps = [SELECT Id FROM User WHERE FirstName = 'Priya' AND LastName = 'Rep' AND IsActive = true LIMIT 1];
        Id visitOwner = reps.isEmpty() ? UserInfo.getUserId() : reps[0].Id;
        List<Visit> visits = new List<Visit>();
        for (Integer v = 0; v < VISIT_COUNT; v++) {
            Integer a = Math.mod(v, accs.size());
            Boolean upcoming = Math.mod(v, 12) == 0;
            Datetime start = upcoming ? now.addDays(1 + Math.mod(v, 14)) : now.addDays(-(1 + Math.mod(v * 7, 180)));
            Visit vis = new Visit(
                                
                AccountId = accs[a].Id,
                OwnerId = visitOwner,
                PlaceId = locs[Math.mod(a, locs.size())].Id,
                Status = upcoming ? futureStatus : pastStatus,
                PlannedVisitStartTime = start,
                PlannedVisitEndTime = start.addMinutes(30),
                Products_Discussed__c = PRODUCT_NAMES[Math.mod(a, prods.size())],
                Visit_Notes__c = 'Synthetic visit note ' + (v + 1) + ': discussed product information.',
                Interaction_Channel__c = VISIT_CHANNELS[Math.mod(v, VISIT_CHANNELS.size())],
                Synthetic_Data__c = true);
            if (!upcoming) {
                vis.ActualVisitStartTime = start;
                vis.ActualVisitEndTime = start.addMinutes(25);
            }
            visits.add(vis);
        }
        insert visits;

        System.debug('SEED COMPLETE: doctors=' + accs.size() + ' consents=' + consents.size()
            + ' products=' + prods.size() + ' content=' + contents.size()
            + ' plans=' + plans.size() + ' visits=' + visits.size());
    }

    public static void cleanup() {
        List<Account> accs = [SELECT Id, PersonIndividualId FROM Account WHERE Synthetic_Data__c = true];
        Set<Id> indIds = new Set<Id>();
        for (Account a : accs) {
            if (a.PersonIndividualId != null) { indIds.add(a.PersonIndividualId); }
        }
        delete [SELECT Id FROM Visit_Survey_Request__c WHERE Visit__r.Synthetic_Data__c = true];
        delete [SELECT Id FROM Visit WHERE Synthetic_Data__c = true];
        delete [SELECT Id FROM Location WHERE Name LIKE 'PP Clinic %'];
        delete [SELECT Id FROM Account_Plan__c WHERE HCP__r.Synthetic_Data__c = true];
        delete [SELECT Id FROM Audit_Log__c WHERE HCP__r.Synthetic_Data__c = true];
        delete [SELECT Id FROM ContactPointTypeConsent WHERE PartyId IN :indIds];
        delete accs;
        delete [SELECT Id FROM Individual WHERE Id IN :indIds];
        delete [SELECT Id FROM Content__c WHERE Name LIKE 'PP %'];
        delete [SELECT Id FROM Product2 WHERE ProductCode LIKE 'PP-%'];
        System.debug('CLEANUP COMPLETE');
    }

        private static Map<String, String> pickCache = new Map<String, String>();

    private static String apiValue(Schema.SObjectField field, String labelOrValue) {
        String key = String.valueOf(field) + '|' + labelOrValue;
        if (pickCache.containsKey(key)) { return pickCache.get(key); }
        for (Schema.PicklistEntry e : field.getDescribe().getPicklistValues()) {
            if (e.isActive() && (e.getLabel() == labelOrValue || e.getValue() == labelOrValue)) {
                pickCache.put(key, e.getValue());
                return e.getValue();
            }
        }
        throw new IllegalArgumentException('No active picklist value matching "'
            + labelOrValue + '" on ' + field);
    }

    private static ContactPointTypeConsent consent(Id party, String channel, String status,
                                                   Datetime fromDt, Datetime toDt) {
        return new ContactPointTypeConsent(
            Name = 'PP ' + channel + ' ' + status,
            PartyId = party,
            ContactPointType = apiValue(ContactPointTypeConsent.ContactPointType, channel),
            PrivacyConsentStatus = apiValue(ContactPointTypeConsent.PrivacyConsentStatus, status),
            EffectiveFrom = fromDt,
            EffectiveTo = toDt,
            CaptureDate = Datetime.now(),
            CaptureSource = 'PharmaPilot synthetic seed');
    }
    private static String pickStatus(List<String> values, List<String> hints) {
        for (String val : values) {
            String lower = val.toLowerCase();
            for (String h : hints) {
                if (lower.contains(h)) { return val; }
            }
        }
        return values.isEmpty() ? null : values[0];
    }
        private static String firstActiveValue(Schema.SObjectField field) {
        for (Schema.PicklistEntry e : field.getDescribe().getPicklistValues()) {
            if (e.isActive()) { return e.getValue(); }
        }
        return null;
    }
}
