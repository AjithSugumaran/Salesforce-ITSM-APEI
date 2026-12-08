import { LightningElement, api } from 'lwc';
import { FlowAttributeChangeEvent } from 'lightning/flowSupport';//Added by Nivas

export default class IncidentDependentPicklistV3 extends LightningElement {
    @api selectedEducationalUnit = '';
    @api selectedCategory = '';
    @api selectedSubcategory = '';

    handleEducationalUnitChange(event) {
        this.selectedEducationalUnit = event.detail.value || '';
        this.selectedCategory = '';
        this.selectedSubcategory = '';
        this.notifyFlow('selectedEducationalUnit', this.selectedEducationalUnit);
        this.notifyFlow('selectedCategory', this.selectedCategory);
        this.notifyFlow('selectedSubcategory', this.selectedSubcategory);
    }

    handleCategoryChange(event) {
        this.selectedCategory = event.detail.value || '';
        this.selectedSubcategory = '';
        this.notifyFlow('selectedCategory', this.selectedCategory);
        this.notifyFlow('selectedSubcategory', this.selectedSubcategory);
    }

    handleSubcategoryChange(event) {
        this.selectedSubcategory = event.detail.value || '';
        this.notifyFlow('selectedSubcategory', this.selectedSubcategory);
    }

    notifyFlow(attributeName, value) {
        this.dispatchEvent(new FlowAttributeChangeEvent(attributeName, value));
    }
}