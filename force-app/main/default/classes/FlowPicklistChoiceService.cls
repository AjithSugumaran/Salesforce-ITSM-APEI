global class FlowPicklistChoiceService {

    global class FlowInput {
        @InvocableVariable(label='Picklist Entries' required=true)
        global List<String> entries;
    }

    @InvocableMethod(label='Generate Choice Set' description='Generates a picklist choice set for use in Flow')
    public static List<PicklistResultWrapper> getPicklist(List<FlowInput> inputs) {
        List<PicklistResultWrapper> results = new List<PicklistResultWrapper>();
        List< PicklistOptionWrapper> values = new List< PicklistOptionWrapper>();

        for (String str : inputs[0].entries) {
            List<String> label_and_value = str.split(';');
            PicklistOptionWrapper obj = new PicklistOptionWrapper();
            obj.label = label_and_value[0];
            obj.value = label_and_value[1];
            values.add(obj);
        }

        PicklistResultWrapper output = new PicklistResultWrapper();
        output.values = values;
        results.add(output);
        return results;
    }

    global class PicklistResultWrapper {
        @InvocableVariable(label='Values')
        global List<PicklistOptionWrapper> values;
    }
}