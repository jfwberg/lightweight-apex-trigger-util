
/**
 * @author         Justus van den Berg (jfwberg@gmail.com)
 * @date           December 2025
 * @copyright      (c) 2025 Justus van den Berg
 * @license        MIT (See LICENSE file in the project root)
 * @description    Class that contains a set of Apex Trigger Utilities to perform basic and recurring
 *                 tasks related triggers like setting checkboxes, Creating exernal Ids etc.
 * 
 * @false-positive PMD.AvoidGlobalModifier This is a utility that is designed to be called from a
 *                                         managed package. It can be used for a user's own custom
 *                                         Implementation, so global is the way to open up this
 *                                         utility for global use.
 * @note           This class is to be used in a managed package and contains Global methods that
 *                 should be made public or private in org based implementations or unlocked
 *                 packages
 */
@SuppressWarnings('PMD.AvoidGlobalModifier,PMD.OneDeclarationPerLine')
global with sharing class Trg {

    /** **************************************************************************************************** **
     **                                            GLOBAL METHODS                                            **
     ** **************************************************************************************************** **/
     /**
     * Populate an External Id field with a UUID v4 for any records where the value
     * is null or not a 36-character UUID.
     *
     * @param records        The list of sObject records to mutate (e.g., Trigger.new).
     * @param sObjectField   The External Id field reference (e.g., Schema.MyObj__c.External_Id__c).
     * @example
     *   utl.Trg.populateExternalId(Trigger.new, Schema.MyObj__c.External_Id__c);
     */
    global static void populateExternalId(sObject[] records, SObjectField sObjectField){
        String externalIdFieldName = sObjectField.toString();
        for (Integer i = 0, max = records.size(); i < max; i++) {
            Object currentVal = records[i].get(externalIdFieldName);
            if (currentVal == null || String.valueOf(currentVal).length() != 36) {
                records[i].put(externalIdFieldName, UUID.randomUUID().toString());
            }
        }
    }


    /**
     * Reset a boolean "ignore trigger" checkbox to false if it is currently true.
     * Intended to be called at the end of a trigger execution (after your logic).
     *
     * @param records        The list of sObject records to mutate (e.g., Trigger.new).
     * @param sObjectField   The boolean checkbox field reference used to bypass logic.
     * @example
     *   utl.Trg.resetIgnoreTriggersFlag(Trigger.new, Schema.MyObj__c.Ignore_Triggers__c);
     */
    global static void resetIgnoreTriggersFlag(sObject[] records, SObjectField sObjectField){
        String ignoreTriggersCheckboxFieldName = sObjectField.toString();
        for (Integer i = 0, max = records.size(); i < max; i++) {
            Object curr = records[i].get(ignoreTriggersCheckboxFieldName);
            if (curr instanceof Boolean && (Boolean)curr) {
                records[i].put(ignoreTriggersCheckboxFieldName, false);
            }
        }
    }


   /**
     * Enforce a single "true" checkbox among siblings per parent and update the parent
     * lookup to point to the (newly) checked child. Designed for after-insert/after-update.
     *
     * Generic and reusable across objects via dynamic schema tokens.
     *
     * Parameters:
     * - triggerRecords:            Trigger.new (child records)
     * - checkboxField:             The child boolean checkbox field that indicates "default/latest"
     * - parentFieldUpdateValue:    The parent lookup-to-child field to update (e.g., Schema_Mapping__c.Latest_Version__c)
     * - parentSObjectLookupField:  The child lookup-to-parent field (e.g., Schema_Mapping_Version__c.Schema_Mapping__c)
     * - parentSObject:             The parent SObjectType token (e.g., Schema_Mapping__c.SObjectType)
     *
     * Behavior:
     * - If a child record in this batch has checkbox = true, uncheck all other siblings for the same parent
     *   that are currently true in the database (but do not change current trigger records).
     * - Update the parent lookup field to the chosen checked child. If multiple children for same parent are checked
     *   in one txn, choose deterministically by latest LastModifiedDate then highest Id.
     *
     * Notes:
     * - Call this from AFTER triggers. It performs SOQL and DML.
     * - Bulk-safe for multiple parents and multiple children.
     * - Does not rely on Trigger.oldMap so it can be used on both after insert and after update.
     */
    @SuppressWarnings('PMD.ApexSOQLInjection,PMD.ExcessiveParameterList')
    global static void updateSingleCheckboxAndUpdateParent(
        SObject[]    triggerRecords,
        SObjectField checkboxField,
        SObjectField parentFieldUpdateValue,
        SObjectField parentSObjectLookupField,
        SObjectType  parentSObject
    ){
        if (triggerRecords == null || triggerRecords.isEmpty()) {
            return;
        }

        // Resolve API names
        final String childFlagApi    = checkboxField?.toString();
        final String childParentApi  = parentSObjectLookupField?.toString();
        final String parentLookupApi = parentFieldUpdateValue?.toString();

        // Group checked children by parent (only from this trigger batch)
        Map<Id, SObject[]> parentIdToCheckedChildren = new Map<Id, SObject[]>();
        Set<Id> allParentIds     = new Set<Id>();
        Set<Id> keepTrueChildIds = new Set<Id>();

        for (SObject rec : triggerRecords) {
            Id parentId = (Id) rec.get(childParentApi);
            if (parentId == null) {
                continue;
            }
            allParentIds.add(parentId);

            Boolean flagVal = (Boolean) rec.get(childFlagApi);
            if (flagVal == true) {
                if (!parentIdToCheckedChildren.containsKey(parentId)) {
                    parentIdToCheckedChildren.put(parentId, new SObject[]{});
                }
                parentIdToCheckedChildren.get(parentId).add(rec);

                Id rid = (Id) rec.get('Id');
                if (rid != null) {
                    keepTrueChildIds.add(rid);
                }
            }
        }

        // If no checked children present in this operation, nothing to do.
        if (parentIdToCheckedChildren.isEmpty()) {
            return;
        }

        // Build dynamic query using child's SObjectType
        String childObjectName = String.valueOf(triggerRecords[0].getSObjectType());

        // Uncheck siblings that are currently true in the DB, excluding the ones in keepTrueChildIds
        if (!allParentIds.isEmpty()) {
            String soql =
                'SELECT Id, ' + childParentApi  + ', ' + childFlagApi +
                ' FROM      ' + childObjectName +
                ' WHERE     ' + childParentApi  + ' IN :allParentIds' +
                ' AND       ' + childFlagApi    + ' = true' +
                (keepTrueChildIds.isEmpty() ? '' : ' AND Id NOT IN :keepTrueChildIds');

            SObject[] toUncheck = new SObject[]{};

            for (SObject sib : Database.query(soql,AccessLevel.SYSTEM_MODE)) {
                // For safety, only uncheck if parent also has a new checked candidate this txn
                Id pId = (Id) sib.get(childParentApi);
                if (!parentIdToCheckedChildren.containsKey(pId)) {
                    continue;
                }
                SObject upd = sib.getSObjectType().newSObject((Id) sib.get('Id'));
                upd.put(childFlagApi, false);
                toUncheck.add(upd);
            }

            if (!toUncheck.isEmpty()) {
                update as system toUncheck;
            }
        }

        // Choose one child per parent to set on the parent lookup,
        // deterministic by LastModifiedDate then Id
        SObject[] parentsToUpdate = new SObject[]{};

        for (Id pId : parentIdToCheckedChildren.keySet()) {
            SObject[] kids = parentIdToCheckedChildren.get(pId);
            if (kids.isEmpty()) {
                continue;
            }

            SObject best     = null;
            Datetime bestLmd = null;

            for (SObject k : kids) {
                Id kidId = (Id) k.get('Id');
                Datetime lmd = (Datetime) k.get('LastModifiedDate');

                if (best == null) {
                    best    = k;
                    bestLmd = lmd;
                    continue;
                }

                Boolean take = false;

                if (bestLmd == null && lmd != null) {
                    // Prefer records with a LastModifiedDate
                    take = true;
                } else if (bestLmd != null && lmd != null && lmd > bestLmd) {
                    // Newer LastModifiedDate wins
                    take = true;
                } else if (bestLmd == lmd) {
                    // Tie-break on Id, lexicographically (Id comparison in Apex is lexicographic)
                    Id bestId = (Id) best.get('Id');
                    take = (kidId != null && bestId != null && kidId > bestId);
                }

                if (take) {
                    best    = k;
                    bestLmd = lmd;
                }
            }

            if (best != null) {
                SObject parent = parentSObject.newSObject(pId);
                parent.put(parentLookupApi, best.get('Id'));
                parentsToUpdate.add(parent);
            }
        }

        if (!parentsToUpdate.isEmpty()) {
            // keep your chosen DML mode; if you really want system-mode DML, re-add `as system`
            update as system parentsToUpdate;
        }
    }


    global static void preventDefaultChange(sObject[] triggerRecords, SObjectField nameField, SObjectField checkboxField, String nameValue, SObjectField overrideField){
        
        if (triggerRecords == null || triggerRecords.isEmpty()){
            return; 
        }

        // Resolve field API names from parameters
        final String nameFieldName     = nameField.toString();
        final String defaultFieldName  = checkboxField.toString();
        final String overrideFieldName = overrideField.toString();
        final String defaultName       = String.isBlank(nameValue) ? 'Default' : nameValue;

        // Context flags
        Boolean isDelete = Trigger.isDelete;
        Boolean isInsert = Trigger.isInsert;
        Boolean isUpdate = Trigger.isUpdate;

        // Old values for update/delete
        List<SObject> oldList = (isInsert ? null : Trigger.old);

        // Query if another persisted default already exists
        Id existingDefaultId = null;
        
        SObject[] rows = Database.query('SELECT Id FROM ' + String.escapeSingleQuotes(triggerRecords[0]?.getSObjectType()?.toString()) + ' WHERE ' + String.escapeSingleQuotes(defaultFieldName) + ' = true WITH SYSTEM_MODE LIMIT 1');
        
        existingDefaultId = rows.isEmpty() ? null : (Id)rows[0].get('Id');
        
        // Count how many records in this batch are attempting to be default
        Integer batchDefaultCount = 0;
        if (isInsert || isUpdate) {
            for (SObject s : triggerRecords) {
                Object flagVal = s.get(defaultFieldName);
                if (flagVal instanceof Boolean && ((Boolean)flagVal) == true) {
                    batchDefaultCount++;
                }
            }
        }

        // Per-record validation
        for (Integer i = 0; i < triggerRecords.size(); i++) {
            SObject recNew = triggerRecords[i];
            SObject recOld = (oldList != null && i < oldList.size()) ? oldList[i] : null;

            Boolean newIsDefault    = (recNew.get(defaultFieldName) instanceof Boolean) ? (Boolean)recNew.get(defaultFieldName) : false;
            Boolean oldIsDefault    = (recOld != null && recOld.get(defaultFieldName) instanceof Boolean) ? (Boolean)recOld.get(defaultFieldName) : null;
            Boolean oldAllowsDelete = (recOld != null && recOld.get(overrideField) instanceof Boolean) ? (Boolean)recOld.get(overrideField) : null;
            String  newName         = (String) recNew.get(nameFieldName);
            String  oldName         = recOld == null ? null : (String) recOld.get(nameFieldName);

            // DELETE: cannot delete the default record
            if (isDelete) {
                if (oldIsDefault == true && !oldAllowsDelete) {
                    recNew.addError('The default record cannot be deleted.');
                }
                continue;
            }

            // UPDATE rules
            if (isUpdate) {
                // Prevent toggling a default off
                if (oldIsDefault == true && newIsDefault == false) {
                    recNew.addError('The default record cannot be updated (Is Default cannot be unchecked).');
                    continue;
                }

                // Prevent changing Name on the default record
                if (oldIsDefault == true && oldName != newName) {
                    recNew.addError('The default record Name cannot be changed.');
                    continue;
                }

                // Non-default -> default
                if ((oldIsDefault == null || oldIsDefault == false) && newIsDefault == true) {
                    // Name must be "Default"
                    if (String.isBlank(newName) || newName != defaultName) {
                        recNew.addError('The default record Name must be "' + defaultName + '".');
                        continue;
                    }
                    // Another default already exists?
                    if (existingDefaultId != null) {
                        recNew.addError('There can be only one default record.');
                        continue;
                    }
                    // Multiple in the same batch trying to become default
                    if (batchDefaultCount > 1) {
                        recNew.addError('There can be only one default record.');
                        continue;
                    }
                }
            }

            // INSERT rules
            if (isInsert) {
                if (newIsDefault == true) {
                    // Name must be "Default"
                    if (String.isBlank(newName) || newName != defaultName) {
                        recNew.addError('The default record Name must be "' + defaultName + '".');
                        continue;
                    }
                    // Only one default allowed globally
                    if (existingDefaultId != null) {
                        recNew.addError('There can be only one default record.');
                        continue;
                    }
                    if (batchDefaultCount > 1) {
                        recNew.addError('There can be only one default record.');
                        continue;
                    }
                }
            }
        }
    }



    /** **************************************************************************************************** **
     **                                       GLOBAL EXCEPTION CLASSES                                       **
     ** **************************************************************************************************** **/
    /**
     * @description Custom exception that is thrown when the Trg Class throws an exception
     */
    global class ApexTriggerUtilException extends Exception{}
}