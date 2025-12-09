# Lightweight - Apex Trigger Util
A lightweight set of commonly used Apex Trigger Utilities

## Package Info
|   |   |   |   |
|---|---|---|---|
|Package Name|**[Lightweight - Apex Trigger Util](https://github.com/jfwberg/lightweight-apex-trigger-util)**||
|Package Version|0.1.0-3||
|Last updated date|Dec 09, 2025||
|Managed Package | <ul><li> `sf package install --wait 30 --security-type AllUsers --package 04tP3000001bUo9IAE`</li><li>`/packaging/installPackage.apexp?p0=04tP3000001bUo9IAE`</li></ul> | [Install in Production](https://login.salesforce.com/packaging/installPackage.apexp?p0=04tP3000001bUo9IAE) | [Install in Sandbox](https://test.salesforce.com/packaging/installPackage.apexp?mgd=true&p0=04tP3000001bUo9IAE)|

## Dependencies
The following packages need to be installed before installing the main package in the order as below. If you are installing the `managed package` you need to install the **managed package** dependencies. If you are installing the `unlocked package` you need to install the **unlocked package** dependencies.
|   |   |   |   |
|---|---|---|---|
|Package Name|**[Lightweight - Apex Unit Test Util v2](https://github.com/jfwberg/lightweight-apex-unit-test-util-v2)**||
|Package Version|2.7.0-1||
|Last updated date|Dec 5, 2025||
|Managed Package | <ul><li> `sf package install --wait 30 --security-type AllUsers --package 04tP3000001adwjIAA`</li><li>`/packaging/installPackage.apexp?p0=04tP3000001adwjIAA`</li></ul> | [Install in Production](https://login.salesforce.com/packaging/installPackage.apexp?p0=04tP3000001adwjIAA) | [Install in Sandbox](https://test.salesforce.com/packaging/installPackage.apexp?mgd=true&p0=04tP3000001adwjIAA)|
|Unlocked Package| <ul><li> `sf package install --wait 30 --security-type AllUsers --package 04tP3000001adv7IAA`</li><li>`/packaging/installPackage.apexp?p0=04tP3000001adv7IAA`</li></ul> | [Install in Production](https://login.salesforce.com/packaging/installPackage.apexp?p0=04tP3000001adv7IAA) | [Install in Sandbox](https://test.salesforce.com/packaging/installPackage.apexp?p0=04tP3000001adv7IAA)         |

# Apex Trigger Utilities
## Populate External Id With UUID
Populate an External Id field with a UUID v4 for any records where the value is null or not a 36-character UUID.
```java
// Method signature
void utl.Trg.populateExternalId(
    sObject[] records,          // Trigger.new
    SObjectField sObjectField   // Schema.Account.External_Id__c, reference a proper schema
);

// Example
utl.Trg.populateExternalId(Trigger.new, Schema.utl__Child_Test_SObject__c.utl__External_Id__c);
```


## Reset Ignore Triggers Flag
Reset a boolean "ignore trigger" checkbox to false if it is currently true.
Intended to be called at the end of a trigger execution (after your logic).
```java
// Method signature
void resetIgnoreTriggersFlag(
    sObject[] records,          // Trigger.new
    SObjectField sObjectField   // Schema.Account.Ignore_Trigger__c
);

// Example
utl.Trg.resetIgnoreTriggersFlag(Trigger.new, Schema.utl__Child_Test_SObject__c.utl__Ignore_Triggers__c);
```

## Update single checkbox and update the parent with a default value
This method allows for a single checkbox on a list of child record to be checked.
If a child record is updated, all other children in the same collection (based on the parent lookup) will be unchecked.
Assumed here is that the parent object has a lookup field to the default child record.

This method is mainly used for things like a primary contact, default versions etc. just to have a link to the latest or default child record. Where there only is a single child.
```java
// Method signature
void utl.Trg.updateSingleCheckboxAndUpdateParent(
    SObject[]    triggerRecords,            // Trigger.new
    SObjectField checkboxField,             // Schema.Contact.Is_Default__c
    SObjectField parentFieldUpdateValue,    // Schema.Account.Primary_Contact__c (lookup)
    SObjectField parentSObjectLookupField,  // Schema.Contact.AccountId (Lookup field to parent, used for grouping of child record)
    SObjectType  parentSObject              // Schema.Account.SObjectType
);

utl.Trg.populateExternalId(Trigger.new, Schema.utl__Child_Test_SObject__c.External_Id__c);
```

## Prevent a default record change
A method that prevents the change of an immutable default record.
You specify a record name (i.e. 'Default') in combination with a checkbox ('i.e. Is_Default__c') and it will be prevented from being updated.
In case you do need to remove the field you select an override field, what that is checked you can modifiy the default record.

This is often used in combination with `utl.Trg.updateSingleCheckboxAndUpdateParent()` to change default records.
```java
// Method signature
void utl.Trg.preventDefaultChange(
    sObject[] triggerRecords,   // Trigger.new
    SObjectField nameField,     // Schema.Parent__c.Name
    SObjectField checkboxField, // Schema.Parent__c.Is_Default__c 
    String nameValue,           // 'Default', default value in combination with Is_Default__c
    SObjectField overrideField  //  Schema.Parent__c.Allow_Delete__c
);

// Example
utl.Trg.updateSingleCheckboxAndUpdateParent(
    Trigger.new,
    utl__Child_Test_SObject__c.utl__Is_Default__c,
    utl__Parent_Test_SObject__c.utl__Primary_Child_Test_sObject__c,
    utl__Child_Test_SObject__c.utl__Parent_Test_SObject__c,
    utl__Parent_Test_SObject__c.SObjectType
);
```