@isTest
public class PicklistOptionWrapperTest {

    @isTest
    static void testLabelAndValueAssignment() {
        PicklistOptionWrapper wrapper = new PicklistOptionWrapper();
        wrapper.label = 'Test Label';
        wrapper.value = 'test_value';

        System.assertEquals('Test Label', wrapper.label);
        System.assertEquals('test_value', wrapper.value);
    }

    @isTest
    static void testDefaultValuesAreNull() {
        PicklistOptionWrapper wrapper = new PicklistOptionWrapper();

        System.assertEquals(null, wrapper.label);
        System.assertEquals(null, wrapper.value);
    }

    @isTest
    static void testLabelAndValueCanBeUpdated() {
        PicklistOptionWrapper wrapper = new PicklistOptionWrapper();
        wrapper.label = 'Initial Label';
        wrapper.value = 'initial_value';

        wrapper.label = 'Updated Label';
        wrapper.value = 'updated_value';

        System.assertEquals('Updated Label', wrapper.label);
        System.assertEquals('updated_value', wrapper.value);
    }
}