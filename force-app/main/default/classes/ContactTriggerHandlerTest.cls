@IsTest
private class ContactTriggerHandlerTest {

    @TestSetup
    static void setupData() {

        List<Account> accounts = new List<Account>{
            new Account(Name = 'Acme A', Count_Contact__c = 0),
            new Account(Name = 'Acme B', Count_Contact__c = 0)
        };

        insert accounts;

        insert new List<Contact>{
            new Contact(
                LastName = 'Alpha',
                AccountId = accounts[0].Id
            ),
            new Contact(
                LastName = 'Beta',
                AccountId = accounts[0].Id
            )
        };
    }

    // Helper method to retrieve test Accounts
    private static Map<String, Account> getAccounts() {

        Map<String, Account> result = new Map<String, Account>();

        for (Account acc : [
            SELECT Id, Name, Count_Contact__c
            FROM Account
            WHERE Name IN ('Acme A', 'Acme B')
        ]) {
            result.put(acc.Name, acc);
        }

        return result;
    }

    // Helper method to assert Account contact count
    private static void assertContactCount(
        Id accountId,
        Integer expectedCount
    ) {

        Account acc = [
            SELECT Id, Count_Contact__c
            FROM Account
            WHERE Id = :accountId
        ];

        System.assertEquals(
            Decimal.valueOf(String.valueOf(expectedCount)),
            acc.Count_Contact__c,
            'Incorrect Contact count for Account: ' + accountId
        );
    }

    // 1. Before Insert + After Insert
    @IsTest
    static void testInsertContact() {

        Map<String, Account> accounts = getAccounts();

        Account accountA = accounts.get('Acme A');

        Test.startTest();

        insert new Contact(
            LastName = 'Gamma',
            AccountId = accountA.Id
        );

        Test.stopTest();

        assertContactCount(accountA.Id, 3);
    }

    // 2. Before Update + After Update
    // Update a field without changing AccountId
    @IsTest
    static void testUpdateContactWithoutReparenting() {

        Account accountA = getAccounts().get('Acme A');

        Contact con = [
            SELECT Id, LastName, AccountId
            FROM Contact
            WHERE AccountId = :accountA.Id
            LIMIT 1
        ];

        Test.startTest();

        con.LastName = 'Updated Alpha';
        update con;

        Test.stopTest();

        assertContactCount(accountA.Id, 2);
    }

    // 3. Update with Account Re-parenting
    @IsTest
    static void testReparentContact() {

        Map<String, Account> accounts = getAccounts();

        Account accountA = accounts.get('Acme A');
        Account accountB = accounts.get('Acme B');

        Contact con = [
            SELECT Id, AccountId
            FROM Contact
            WHERE AccountId = :accountA.Id
            LIMIT 1
        ];

        Test.startTest();

        con.AccountId = accountB.Id;
        update con;

        Test.stopTest();

        assertContactCount(accountA.Id, 1);
        assertContactCount(accountB.Id, 1);
    }

    // 4. After Delete
    @IsTest
    static void testDeleteContact() {

        Account accountA = getAccounts().get('Acme A');

        Contact con = [
            SELECT Id
            FROM Contact
            WHERE AccountId = :accountA.Id
            LIMIT 1
        ];

        Test.startTest();

        delete con;

        Test.stopTest();

        assertContactCount(accountA.Id, 1);
    }

    // 5. After Undelete
    @IsTest
    static void testUndeleteContact() {

        Account accountA = getAccounts().get('Acme A');

        Contact con = [
            SELECT Id
            FROM Contact
            WHERE AccountId = :accountA.Id
            LIMIT 1
        ];

        Test.startTest();

        delete con;
        undelete con;

        Test.stopTest();

        assertContactCount(accountA.Id, 2);
    }

    // 6. Bulk Insert
    @IsTest
    static void testBulkInsert() {

        Account accountB = getAccounts().get('Acme B');

        List<Contact> contacts = new List<Contact>();

        for (Integer i = 0; i < 200; i++) {

            contacts.add(new Contact(
                LastName = 'Bulk Contact ' + i,
                AccountId = accountB.Id
            ));
        }

        Test.startTest();

        insert contacts;

        Test.stopTest();

        assertContactCount(accountB.Id, 200);
    }

    // 7. Bulk Update / Re-parenting
    @IsTest
    static void testBulkReparenting() {

        Map<String, Account> accounts = getAccounts();

        Account accountA = accounts.get('Acme A');
        Account accountB = accounts.get('Acme B');

        List<Contact> contacts = [
            SELECT Id, AccountId
            FROM Contact
            WHERE AccountId = :accountA.Id
        ];

        Test.startTest();

        for (Contact con : contacts) {
            con.AccountId = accountB.Id;
        }

        update contacts;

        Test.stopTest();

        assertContactCount(accountA.Id, 0);
        assertContactCount(accountB.Id, 2);
    }

    // 8. Contact without Account
    // Covers early-return condition in handler
    @IsTest
    static void testContactWithoutAccount() {

        Test.startTest();

        insert new Contact(
            LastName = 'Independent Contact'
        );

        Test.stopTest();

        Map<String, Account> accounts = getAccounts();

        assertContactCount(
            accounts.get('Acme A').Id,
            2
        );

        assertContactCount(
            accounts.get('Acme B').Id,
            0
        );
    }

    // 9. Bulk Delete
    @IsTest
    static void testBulkDelete() {

        Account accountA = getAccounts().get('Acme A');

        List<Contact> contacts = [
            SELECT Id
            FROM Contact
            WHERE AccountId = :accountA.Id
        ];

        Test.startTest();

        delete contacts;

        Test.stopTest();

        assertContactCount(accountA.Id, 0);
    }
}