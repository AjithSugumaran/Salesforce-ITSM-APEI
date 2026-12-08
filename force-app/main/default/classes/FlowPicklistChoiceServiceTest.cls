@isTest
public class FlowPicklistChoiceServiceTest {

    @isTest
    static void testGetPicklistSingleEntry() {
        FlowPicklistChoiceService.FlowInput input = new FlowPicklistChoiceService.FlowInput();
        input.entries = new List<String>{ 'Option A;optionA' };

        List<FlowPicklistChoiceService.PicklistResultWrapper> results =
            FlowPicklistChoiceService.getPicklist(new List<FlowPicklistChoiceService.FlowInput>{ input });

        System.assertEquals(1, results.size());
        System.assertEquals(1, results[0].values.size());
        System.assertEquals('Option A', results[0].values[0].label);
        System.assertEquals('optionA', results[0].values[0].value);
    }

    @isTest
    static void testGetPicklistMultipleEntries() {
        FlowPicklistChoiceService.FlowInput input = new FlowPicklistChoiceService.FlowInput();
        input.entries = new List<String>{
            'Option A;optionA',
            'Option B;optionB',
            'Option C;optionC'
        };

        List<FlowPicklistChoiceService.PicklistResultWrapper> results =
            FlowPicklistChoiceService.getPicklist(new List<FlowPicklistChoiceService.FlowInput>{ input });

        System.assertEquals(1, results.size());
        System.assertEquals(3, results[0].values.size());
        System.assertEquals('Option A', results[0].values[0].label);
        System.assertEquals('optionA', results[0].values[0].value);
        System.assertEquals('Option B', results[0].values[1].label);
        System.assertEquals('optionB', results[0].values[1].value);
        System.assertEquals('Option C', results[0].values[2].label);
        System.assertEquals('optionC', results[0].values[2].value);
    }

    @isTest
    static void testGetPicklistOnlyFirstInputIsProcessed() {
        FlowPicklistChoiceService.FlowInput input1 = new FlowPicklistChoiceService.FlowInput();
        input1.entries = new List<String>{ 'First;first' };

        FlowPicklistChoiceService.FlowInput input2 = new FlowPicklistChoiceService.FlowInput();
        input2.entries = new List<String>{ 'Second;second' };

        List<FlowPicklistChoiceService.PicklistResultWrapper> results =
            FlowPicklistChoiceService.getPicklist(
                new List<FlowPicklistChoiceService.FlowInput>{ input1, input2 });

        System.assertEquals(1, results.size());
        System.assertEquals(1, results[0].values.size());
        System.assertEquals('First', results[0].values[0].label);
        System.assertEquals('first', results[0].values[0].value);
    }

    @isTest
    static void testGetPicklistEmptyEntries() {
        FlowPicklistChoiceService.FlowInput input = new FlowPicklistChoiceService.FlowInput();
        input.entries = new List<String>();

        List<FlowPicklistChoiceService.PicklistResultWrapper> results =
            FlowPicklistChoiceService.getPicklist(new List<FlowPicklistChoiceService.FlowInput>{ input });

        System.assertEquals(1, results.size());
        System.assertEquals(0, results[0].values.size());
    }

    @isTest
    static void testPicklistResultWrapperValuesNotNull() {
        FlowPicklistChoiceService.FlowInput input = new FlowPicklistChoiceService.FlowInput();
        input.entries = new List<String>{ 'Label;val' };

        List<FlowPicklistChoiceService.PicklistResultWrapper> results =
            FlowPicklistChoiceService.getPicklist(new List<FlowPicklistChoiceService.FlowInput>{ input });

        System.assertNotEquals(null, results[0].values);
    }
}