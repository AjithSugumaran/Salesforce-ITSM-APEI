import { LightningElement, wire } from 'lwc';
import getActiveBanner from '@salesforce/apex/SiteBannerController.getActiveBanner';

const ACCENT_COLORS = {
    green: '#2e844a',
    red: '#ba0517',
    yellow: '#e4a201'
};

export default class SiteBanner extends LightningElement {
    banner;
    error;

    @wire(getActiveBanner)
    wiredBanner({ data, error }) {
        if (data) {
            this.banner = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.banner = undefined;
        } else {
            this.banner = undefined;
            this.error = undefined;
        }
    }

    get showBanner() {
        return !!(
            this.banner &&
            (this.banner.Banner_Header__c || this.banner.Banner_Description__c)
        );
    }

    get background() {
        return (this.banner && this.banner.Banner_Background__c
            ? this.banner.Banner_Background__c
            : 'Green'
        ).toLowerCase();
    }

    get accentColor() {
        return ACCENT_COLORS[this.background] || ACCENT_COLORS.green;
    }

    get bannerStyle() {
        return `--site-banner-accent: ${this.accentColor};`;
    }

    get bannerClass() {
        return `site-banner site-banner_${this.background}`;
    }

    get iconName() {
        switch (this.background) {
            case 'red':
                return 'utility:error';
            case 'yellow':
                return 'utility:warning';
            case 'green':
            default:
                return 'utility:success';
        }
    }

    get showButton() {
        return !!(
            this.banner &&
            this.banner.Display_Button__c &&
            this.banner.Banner_Button_Label__c &&
            this.banner.Banner_Button_URL__c
        );
    }
}